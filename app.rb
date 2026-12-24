require 'bundler/setup'
require 'sinatra/base'
require 'haml'
require 'bibtex'
require_relative 'helpers/bib_helpers'
require_relative 'lib/publication_content'

class Website < Sinatra::Base
  set :root, __dir__
  # Existing templates intentionally contain HTML in their content strings.
  set :haml, escape_html: false

  bibliography = BibTeX.open(File.join(root, 'public/files/dickerson.bib'))
  strings = bibliography.q('@string')
  bibliography.each { |entry| entry.replace(strings) }
  set :bibliography, bibliography

  set :publication_sections, PublicationContent.load(
    File.join(root, 'content/publications.yml'), bibliography
  )

  helpers BibliographyHelpers

  before do
    @active = :none
  end

  PAGES = {
    '/research' => [:research, 'Research', :research],
    '/blog' => [:blog, 'Blog', :blog],
    '/pubs' => [:publications, 'Publications', :publications],
    '/industry' => [:industry, 'Industry Experience', :industry],
    '/lab' => [:lab, 'Dickerson Lab', :lab],
    '/side_projects' => [:side_projects, 'Side Projects', :side_projects],
    '/service' => [:service, 'Service', :service]
  }.freeze

  def self.page_paths
    ['/', *PAGES.keys]
  end

  PAGES.each do |path, (template, subtitle, active)|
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
