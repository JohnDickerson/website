require 'minitest/autorun'
require 'tmpdir'
require 'fileutils'
require 'open3'
require_relative '../lib/deployment'

class DeploymentTest < Minitest::Test
  SCRIPT = File.expand_path('../lib/deploy_remote.sh', __dir__)
  FIRST = '20261224T120000Z-12345678'
  SECOND = '20261224T120001Z-87654321'

  def setup
    @home = Dir.mktmpdir('deployment-test-')
    @live = File.join(@home, 'example.com')
    @state = File.join(@home, '.website-deploy/example.com')
    FileUtils.mkdir_p(File.join(@live, '.well-known'))
    File.write(File.join(@live, 'index.html'), 'old homepage')
    File.write(File.join(@live, 'obsolete.html'), 'old page')
    File.write(File.join(@live, '.htaccess'), 'hosting settings')
    File.write(File.join(@live, '.well-known/challenge'), 'challenge')
  end

  def teardown
    FileUtils.remove_entry(@home)
  end

  def remote(*arguments, success: true, environment: {})
    output, status = Open3.capture2e({ 'WEBSITE_DEPLOY_HOME' => @home }.merge(environment),
                                    'bash', SCRIPT, arguments.shift, 'example.com', *arguments)
    assert_equal success, status.success?, output
    output
  end

  def stage(marker: true)
    remote('prepare', FIRST)
    source = File.join(@home, 'source')
    FileUtils.mkdir_p(File.join(source, 'blog'))
    File.write(File.join(source, 'index.html'), 'new homepage')
    File.write(File.join(source, 'blog/index.html'), 'new blog')
    File.write(File.join(source, '.website-generated'), '') if marker
    File.write(File.join(source, '.htaccess'), 'must not replace hosting settings')
    archive = File.join(@state, 'staging', FIRST, 'website.tgz')
    output, status = Open3.capture2e({ 'COPYFILE_DISABLE' => '1' }, 'tar', '-czf', archive, '-C', source, '.')
    assert status.success?, output
  end

  def assert_original
    assert_equal 'old homepage', File.read(File.join(@live, 'index.html'))
    assert_equal 'old page', File.read(File.join(@live, 'obsolete.html'))
    assert_equal 'hosting settings', File.read(File.join(@live, '.htaccess'))
    assert_equal 'challenge', File.read(File.join(@live, '.well-known/challenge'))
    refute File.exist?(File.join(@live, 'blog'))
  end

  def test_check_is_read_only_and_rejects_a_symlink_web_root
    remote('check')
    refute File.exist?(@state)
    assert_original
    FileUtils.mv(@live, "#{@live}-real")
    File.symlink("#{@live}-real", @live)
    remote('check', success: false)
    refute File.exist?(@state)
  end

  def test_publish_and_rollback_preserve_configuration_and_save_both_versions
    stage
    remote('apply', FIRST)
    assert_equal 'new homepage', File.read(File.join(@live, 'index.html'))
    assert_equal 'new blog', File.read(File.join(@live, 'blog/index.html'))
    assert_equal 'hosting settings', File.read(File.join(@live, '.htaccess'))
    assert_equal 'challenge', File.read(File.join(@live, '.well-known/challenge'))
    refute File.exist?(File.join(@live, 'obsolete.html'))
    refute File.exist?(File.join(@live, '.website-generated'))
    refute File.exist?(File.join(@live, 'website.tgz'))
    assert_equal 'old page', File.read(File.join(@state, 'backups', FIRST, 'files/obsolete.html'))
    assert File.file?(File.join(@state, 'backups', FIRST, 'ready'))
    refute File.exist?(File.join(@state, 'staging', FIRST))
    refute File.exist?(File.join(@state, 'lock'))
    assert_equal 0o755, File.stat(File.join(@live, 'blog')).mode & 0o777
    assert_equal 0o644, File.stat(File.join(@live, 'blog/index.html')).mode & 0o777
    assert_equal 0o700, File.stat(@state).mode & 0o777

    remote('rollback', SECOND, FIRST)
    assert_original
    assert_equal 'new homepage', File.read(File.join(@state, 'backups', SECOND, 'files/index.html'))
    refute File.exist?(File.join(@state, 'lock'))
  end

  def test_bad_archive_does_not_change_live_content
    stage(marker: false)
    remote('apply', FIRST, success: false)
    assert_original
    refute File.exist?(File.join(@state, 'backups', FIRST))
    refute File.exist?(File.join(@state, 'lock'))
  end

  def test_lock_blocks_concurrent_publish
    stage
    FileUtils.mkdir(File.join(@state, 'lock'))
    remote('apply', FIRST, success: false)
    assert_original
    refute File.exist?(File.join(@state, 'backups', FIRST))
    assert File.directory?(File.join(@state, 'lock'))
  end

  def test_failed_sync_restores_previous_content
    stage
    real_rsync = Open3.capture2('bash', '-c', 'command -v rsync').first.strip
    commands = File.join(@home, 'commands')
    FileUtils.mkdir(commands)
    stub = File.join(commands, 'rsync')
    File.write(stub, <<~SH)
      #!/usr/bin/env bash
      if [[ ! -f "$WEBSITE_DEPLOY_HOME/failed-once" ]]; then
        touch "$WEBSITE_DEPLOY_HOME/failed-once"
        echo 'partial upload' > "$WEBSITE_DEPLOY_HOME/example.com/index.html"
        exit 23
      fi
      exec #{Shellwords.escape(real_rsync)} "$@"
    SH
    File.chmod(0o755, stub)
    output = remote('apply', FIRST, success: false, environment: { 'PATH' => "#{commands}:#{ENV.fetch('PATH')}" })
    assert_includes output, 'previous content restored'
    assert_original
    assert File.file?(File.join(@state, 'backups', FIRST, 'ready'))
    refute File.exist?(File.join(@state, 'lock'))
  end

  def test_invalid_targets_and_backup_ids_are_rejected_before_connecting
    ['../escape', '/tmp', 'site;touch bad', '.'].each do |directory|
      assert_raises(RuntimeError) { Deployment.new('DEPLOY_DIR' => directory) }
    end
    assert_raises(RuntimeError) { Deployment.new('DEPLOY_HOST' => '-oProxyCommand=bad') }
    assert_raises(RuntimeError) { Deployment.new({}).run(['--rollback', '../bad']) }
    assert_raises(RuntimeError) { Deployment.new({}).run(['--publish', 'extra']) }
    remote('rollback', SECOND, FIRST, success: false)
    assert_original
  end
end
