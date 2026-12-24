require 'tmpdir'
require 'shellwords'
require 'securerandom'

# SSH credentials stay on the user's computer. No credentials or deployment
# permissions are granted to GitHub Actions or to repository contributors.
class Deployment
  ROOT = File.expand_path('..', __dir__)
  RELEASE = /\A\d{8}T\d{6}Z-[a-f0-9]{8}\z/

  def initialize(env = ENV)
    @host = env.fetch('DEPLOY_HOST', 'thespook_@jpdickerson.com')
    @site = env.fetch('DEPLOY_DIR', 'jpdickerson.com')
    raise 'Invalid DEPLOY_HOST' unless @host.match?(/\A[a-zA-Z0-9][a-zA-Z0-9_.@-]*\z/)
    raise 'DEPLOY_DIR must be a single directory name under your SSH home' unless @site.match?(/\A[a-zA-Z0-9][a-zA-Z0-9._-]*\z/) && !@site.include?('..')
    @ssh_options = ['-o', 'StrictHostKeyChecking=yes', '-o', 'ConnectTimeout=15']
    @ssh_options += ['-o', 'BatchMode=yes'] if env['DEPLOY_BATCH'] == '1'
    identity = env['DEPLOY_IDENTITY_FILE']
    @ssh_options += ['-i', File.expand_path(identity), '-o', 'IdentitiesOnly=yes'] if identity && !identity.empty?
  end

  def run(arguments)
    action = arguments[0] || '--help'
    unless %w[--help --check --dry-run --publish --rollback].include?(action)
      raise 'Unknown option. Run bin/deploy --help.'
    end
    expected = action == '--rollback' ? 2 : (arguments.empty? ? 0 : 1)
    raise 'Unexpected arguments. Run bin/deploy --help.' unless arguments.length == expected
    if action == '--help'
      puts <<~HELP
        Usage: bin/deploy --check | --dry-run | --publish | --rollback BACKUP_ID

        --check       Verify SSH access, directory, and remote tools (read-only).
        --dry-run     Build locally and show remote file changes (no remote writes).
        --publish     Test, build, upload, back up the live site, then publish.
        --rollback ID Restore a backup, first backing up the current site.

        Target: #{@host}:~/#{@site}/
        Top-level hidden files/directories (including .htaccess and .well-known)
        are preserved. Backups stay outside the web root and are not auto-deleted.
        SSH uses your normal login/key and may prompt in your terminal.
        Optional environment: DEPLOY_HOST, DEPLOY_DIR, DEPLOY_IDENTITY_FILE.
      HELP
      return
    end
    restore = arguments[1]
    raise 'Invalid backup ID' if restore && !restore.match?(RELEASE)
    Dir.chdir(ROOT) do
      build(action == '--publish') if %w[--dry-run --publish].include?(action)
      # Keep the control socket below macOS's Unix socket path-length limit.
      Dir.mktmpdir('website-ssh-', '/tmp') do |directory|
        @connection = @ssh_options + ['-o', 'ControlMaster=auto', '-o', 'ControlPersist=60',
                                     '-o', "ControlPath=#{directory}/socket"]
        begin
          remote('check')
          case action
          when '--dry-run'
            command('rsync', '-rlptcn', '--delete-after', '--itemize-changes',
                    '--exclude=/.*', '-e', Shellwords.join(['ssh', *@connection]),
                    '_site/', "#{@host}:#{@site}/")
          when '--publish'
            release = new_release
            command({ 'COPYFILE_DISABLE' => '1' }, 'tar', '-czf', 'website.tgz', '-C', '_site', '.')
            remote('prepare', release)
            command('scp', *@connection, 'website.tgz', "#{@host}:.website-deploy/#{@site}/staging/#{release}/website.tgz")
            remote('apply', release)
          when '--rollback'
            remote('rollback', new_release, restore)
          end
        ensure
          system('ssh', *@connection, '-O', 'exit', @host, out: File::NULL, err: File::NULL)
        end
      end
    end
  end

  private

  def command(*arguments)
    raise "Command failed: #{arguments.reject { |arg| arg.is_a?(Hash) }.first}" unless system(*arguments)
  end

  def build(test)
    command('bash', '-c', 'source bin/environment; website_bundle')
    command('bundle', 'exec', 'rake', *(test ? ['test', 'build'] : ['build']))
    raise 'Missing generated site marker' unless File.file?('_site/.website-generated') && File.size?('_site/index.html')
    raise 'Generated site contains symlinks' unless Dir.glob('_site/**/*', File::FNM_DOTMATCH).none? { |path| File.symlink?(path) }
  end

  def remote(operation, *args)
    script = File.open(File.join(ROOT, 'lib/deploy_remote.sh'))
    invocation = Shellwords.join(['bash', '-s', '--', operation, @site, *args])
    unless system('ssh', *@connection, @host, invocation, in: script)
      raise "Remote #{operation} failed. Review the SSH/server message above; the command did not complete."
    end
  ensure
    script&.close
  end

  def new_release
    "#{Time.now.utc.strftime('%Y%m%dT%H%M%SZ')}-#{SecureRandom.hex(4)}"
  end
end

if $PROGRAM_NAME == __FILE__
  begin
    Deployment.new.run(ARGV)
  rescue StandardError => error
    warn error.message
    exit 1
  end
end
