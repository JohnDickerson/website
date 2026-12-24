require 'rake/testtask'

Rake::TestTask.new(:test) do |test|
  # BibTeX's parser emits Ruby 3.4 deprecations under Rake's verbose mode.
  test.warning = false
  test.pattern = 'test/**/*_test.rb'
end

task default: :test

desc 'Run the site at http://localhost:9292'
task :rundev do
  sh 'bundle exec rackup --host 127.0.0.1 --port 9292'
end

desc 'Build a static website in _site without starting a server'
task :build do
  require_relative 'app'
  require_relative 'lib/static_site'
  output = StaticSite.new(app: Website, public_dir: Website.public_folder,
                          output: File.join(__dir__, '_site')).build(paths: Website.page_paths)
  puts "Built #{Website.page_paths.length} routes and copied public assets to #{output}"
end
