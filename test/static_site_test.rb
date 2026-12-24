ENV['RACK_ENV'] = 'test'
require_relative '../app'
require_relative '../lib/static_site'
require 'minitest/autorun'
require 'digest'

class StaticSiteTest < Minitest::Test
  def setup
    @temporary = Dir.mktmpdir('website-test-')
    @output = File.join(@temporary, 'site')
  end

  def teardown
    FileUtils.remove_entry(@temporary)
  end

  def builder(app = Website, public_dir = Website.public_folder)
    StaticSite.new(app: app, public_dir: public_dir, output: @output)
  end

  def test_real_site_matches_routes_assets_and_repeated_builds
    builder.build(paths: Website.page_paths)
    Website.page_paths.each do |path|
      expected = Rack::MockRequest.new(Website).get(path, 'HTTP_HOST' => 'localhost').body
      assert_equal expected, File.read((path == '/blog/feed.xml' ? File.join(@output, 'blog/feed.xml') : File.join(@output, path.delete_prefix('/'), 'index.html'))), path
    end
    Dir.glob('**/*', base: Website.public_folder, flags: File::FNM_DOTMATCH).each do |relative|
      source = File.join(Website.public_folder, relative)
      next unless File.file?(source)
      assert_equal Digest::SHA256.file(source).hexdigest,
                   Digest::SHA256.file(File.join(@output, relative)).hexdigest, relative
    end
    first = manifest
    File.write(File.join(@output, 'stale.html'), 'obsolete output')
    builder.build(paths: Website.page_paths)
    assert_equal first, manifest
    refute File.exist?(File.join(@output, 'stale.html'))
  end

  def test_failed_render_preserves_previous_build
    assets = File.join(@temporary, 'public')
    FileUtils.mkdir_p(assets)
    good = ->(_env) { [200, { 'content-type' => 'text/html' }, ['<h1>Old site</h1>']] }
    builder(good, assets).build(paths: ['/'])
    previous = manifest
    bad = ->(_env) { [500, { 'content-type' => 'text/html' }, ['Error']] }
    assert_raises(RuntimeError) { builder(bad, assets).build(paths: ['/']) }
    assert_equal previous, manifest
  end

  def test_unmarked_directory_and_symlink_are_not_replaced
    FileUtils.mkdir_p(@output)
    File.write(File.join(@output, 'valuable.txt'), 'keep')
    assert_raises(ArgumentError) { builder.build(paths: ['/']) }
    assert_equal 'keep', File.read(File.join(@output, 'valuable.txt'))
    linked_output = File.join(@temporary, 'linked-site')
    File.symlink(@output, linked_output)
    assert_raises(ArgumentError) do
      StaticSite.new(app: Website, public_dir: Website.public_folder,
                     output: linked_output).build(paths: ['/'])
    end
  end

  def test_invalid_route_and_asset_collision_fail_without_publishing
    assets = File.join(@temporary, 'public')
    FileUtils.mkdir_p(assets)
    assert_raises(ArgumentError) { builder(Website, assets).build(paths: ['/../escape']) }
    refute File.exist?(@output)
    File.write(File.join(assets, 'index.html'), 'original asset')
    assert_raises(RuntimeError) { builder(Website, assets).build(paths: ['/']) }
    refute File.exist?(@output)
  end

  private

  def manifest
    Dir.glob('**/*', base: @output, flags: File::FNM_DOTMATCH).sort.filter_map do |relative|
      file = File.join(@output, relative)
      [relative, Digest::SHA256.file(file).hexdigest] if File.file?(file)
    end.to_h
  end
end
