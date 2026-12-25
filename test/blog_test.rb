ENV['RACK_ENV'] = 'test'
require_relative '../app'
require_relative '../lib/static_site'
require 'minitest/autorun'
require 'tmpdir'
require 'fileutils'
require 'nokogiri'

class BlogTest < Minitest::Test
  def setup
    @directory = Dir.mktmpdir('blog-test-')
    @posts = File.join(@directory, 'posts')
    FileUtils.mkdir_p(File.join(@posts, 'drafts'))
    @app = Class.new(Website)
    @app.set :blog_directory, @posts
    @app.set :blog_preview, false
    @app.set :environment, :development
  end

  def teardown
    FileUtils.remove_entry(@directory)
  end

  def write_post(slug, date: '2026-12-24', draft: false, local: false,
                 title: 'A post & a title', body: "## Heading\n\nA **bold** idea.\n")
    metadata = { 'title' => title, 'date' => date, 'slug' => slug,
                 'summary' => 'A summary with <tags> & punctuation.', 'draft' => draft }
    path = File.join(@posts, (local ? 'drafts' : ''), "#{slug}.md")
    File.write(path, metadata.to_yaml + "---\n\n" + body)
    path
  end

  def get(path, **environment)
    Rack::MockRequest.new(@app).get(path, { 'HTTP_HOST' => 'localhost' }.merge(environment))
  end

  def test_markdown_index_posts_and_feed_share_published_content
    write_post('older', date: '2026-12-23')
    write_post('newer', title: '<script>not markup</script>', body: <<~MARKDOWN)
      ## Heading

      A **bold** idea and [a link](https://example.org/).

      | Column | Value |
      | --- | --- |
      | One | Two |

      ```ruby
      puts 'hello'
      ```

      <script>alert(1)</script>
      <img src="x" onerror="alert(1)">
      [unsafe](javascript:alert(1))
    MARKDOWN
    write_post('hidden', draft: true)
    assert_equal %w[newer older], BlogContent.load(@posts).map(&:slug)
    index = Nokogiri::HTML(get('/blog').body)
    assert_equal ['/blog/newer/', '/blog/older/'], index.css('article h2 a').map { |a| a['href'] }
    ['/blog/newer', '/blog/newer/'].each do |path|
      response = get(path)
      assert_equal 200, response.status
      doc = Nokogiri::HTML(response.body)
      assert_equal '<script>not markup</script>', doc.at_css('h1').text
      assert_equal 'bold', doc.at_css('.blog-body strong').text
      assert doc.at_css('.blog-body table')
      assert doc.at_css('.blog-body pre code')
      assert_empty doc.css('.blog-body script, .blog-body [onerror], .blog-body a[href^="javascript:"]')
      assert_equal 'https://jpdickerson.com/blog/newer/', doc.at_css('link[rel="canonical"]')['href']
      assert_equal '/blog', doc.at_css('nav li.active a')['href']
    end
    feed = get('/blog/feed.xml')
    assert_equal 200, feed.status
    assert_includes feed['content-type'], 'application/rss+xml'
    parsed = RSS::Parser.parse(feed.body)
    assert_equal ['https://jpdickerson.com/blog/newer/', 'https://jpdickerson.com/blog/older/'], parsed.items.map(&:link)
    assert_equal 'A summary with <tags> & punctuation.', parsed.items.first.description
    assert_equal 404, get('/blog/missing/').status
    assert_equal 404, get('/blog/hidden/').status
  end

  def test_drafts_are_local_only_even_when_building_from_preview_mode
    write_post('public')
    write_post('flagged-draft', draft: true)
    write_post('local-draft', local: true, draft: false, title: 'Local secret')
    assert_equal 404, get('/blog/local-draft/').status
    @app.set :blog_preview, true
    preview = get('/blog/local-draft/')
    assert_equal 200, preview.status
    assert_equal 'noindex, nofollow', preview['x-robots-tag']
    assert_equal 'no-store', preview['cache-control']
    assert_includes get('/blog').body, 'Local secret'
    refute_includes preview.body, 'google-analytics.com'
    refute_includes get('/blog').body, 'google-analytics.com'
    refute_includes get('/blog/feed.xml').body, 'Local secret'
    assert_equal 404, get('/blog/local-draft/', 'website.static_build' => true).status

    assets = File.join(@directory, 'public')
    FileUtils.mkdir_p(assets)
    output = File.join(@directory, 'output')
    StaticSite.new(app: @app, public_dir: assets, output: output).build(paths: @app.page_paths)
    assert File.file?(File.join(output, 'blog/public/index.html'))
    assert File.file?(File.join(output, 'blog/feed.xml'))
    refute File.exist?(File.join(output, 'blog/local-draft'))
    refute File.exist?(File.join(output, 'blog/flagged-draft'))
    refute_includes File.read(File.join(output, 'blog/index.html')), 'Local secret'
    @app.set :environment, :production
    assert_equal 404, get('/blog/local-draft/').status
  end

  def test_validation_rejects_bad_metadata_and_duplicate_slugs
    path = write_post('valid')
    original = File.read(path)
    [original.sub('slug: valid', 'slug: ../escape'),
     original.sub('draft: false', 'draft: maybe'),
     original.sub('2026-12-24', '2026-02-30'),
     "No front matter\n", "---\n- a list\n---\nBody\n"].each do |invalid|
      File.write(path, invalid)
      assert_raises(ArgumentError) { BlogContent.load(@posts) }
    end
    File.write(path, original)
    File.write(File.join(@posts, 'duplicate.md'), original)
    error = assert_raises(ArgumentError) { BlogContent.load(@posts) }
    assert_includes error.message, 'Duplicate blog slugs'
  end

  def test_published_social_cards_reference_a_public_png
    posts = BlogContent.load(Website.blog_directory).select(&:social_image_alt)
    posts.each do |post|
      request = Rack::MockRequest.new(Website)
      page = Nokogiri::HTML(request.get(post.path, 'HTTP_HOST' => 'localhost').body)
      assert_equal post.url, page.at_css('meta[property="og:url"]')['content']
      assert_equal 'summary_large_image', page.at_css('meta[name="twitter:card"]')['content']
      image = page.at_css('meta[property="og:image"]')['content']
      assert_equal image, page.at_css('meta[name="twitter:image"]')['content']
      assert image.start_with?("#{BlogContent::SITE_URL}/images/blog/")
      png = request.get(URI(image).path, 'HTTP_HOST' => 'localhost')
      assert_equal 200, png.status
      assert_equal 'image/png', png.media_type
      dimensions = png.body.byteslice(16, 8).unpack('NN')
      assert_includes [[1200, 627], [2400, 1254]], dimensions
      assert_equal dimensions, %w[width height].map { |axis| page.at_css("meta[property='og:image:#{axis}']")['content'].to_i }
      assert_operator png.body.bytesize, :<, 5_000_000
    end
  end

  def test_markdown_changes_are_visible_without_restarting
    path = write_post('editable')
    assert_includes get('/blog/editable/').body, 'A <strong>bold</strong> idea'
    File.write(path, File.read(path).sub('A **bold** idea.', 'Updated prose.'))
    assert_includes get('/blog/editable/').body, 'Updated prose.'
  end
end
