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
