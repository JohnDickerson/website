require 'bundler/setup'
require 'sinatra/base'
require 'haml'
require 'bibtex'
require_relative 'helpers/bib_helpers'

class Website < Sinatra::Base
  set :root, __dir__
  # Existing templates intentionally contain HTML in their content strings.
  set :haml, escape_html: false

  bibliography = BibTeX.open(File.join(root, 'public/files/dickerson.bib'))
  strings = bibliography.q('@string')
  bibliography.each { |entry| entry.replace(strings) }
  set :bibliography, bibliography

  helpers BibliographyHelpers

  before do
    @active = :none
  end

  {
    '/research' => [:research, 'Research', :research],
    '/pubs' => [:publications, 'Publications', :publications],
    '/industry' => [:industry, 'Industry Experience', :industry],
    '/lab' => [:lab, 'Dickerson Lab', :lab],
    '/side_projects' => [:side_projects, 'Side Projects', :side_projects],
    '/service' => [:service, 'Service', :service]
  }.each do |path, (template, subtitle, active)|
    [path, "#{path}/"].each do |route|
      get route do
        @subtitle = subtitle
        @active = active
        haml template
      end
    end
  end

  get '/' do
    haml :index
  end
end
