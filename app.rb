require 'bundler/setup'
require 'sinatra/base'
require 'haml'
require 'bibtex'
require_relative 'helpers/bib_helpers'
require_relative 'lib/publication_content'
require_relative 'lib/blog_content'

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

  set :blog_directory, File.join(root, 'content/blog')
  set :blog_preview, ENV['BLOG_PREVIEW'] == '1'

  helpers BibliographyHelpers

  before do
    @active = :none
  end

  PAGES = {
    '/research' => [:research, 'Research', :research],
    '/pubs' => [:publications, 'Publications', :publications],
    '/industry' => [:industry, 'Industry Experience', :industry],
    '/lab' => [:lab, 'Dickerson Lab', :lab],
    '/side_projects' => [:side_projects, 'Side Projects', :side_projects],
    '/service' => [:service, 'Service', :service]
  }.freeze

  def self.page_paths
    ['/', *PAGES.keys, '/blog', *BlogContent.load(blog_directory).map(&:path), '/blog/feed.xml']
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

  helpers do
    def blog_preview?
      settings.environment == :development && settings.blog_preview &&
        !request.env['website.static_build']
    end

    def blog_posts
      # Read on each request so Markdown edits show up on refresh.
      BlogContent.load(settings.blog_directory, include_drafts: blog_preview?)
    end
  end

  ['/blog', '/blog/'].each do |path|
    get path do
      @subtitle = 'Blog'
      @active = :blog
      @posts = blog_posts
      haml :blog
    end
  end

  get '/blog/feed.xml' do
    content_type 'application/rss+xml'
    BlogContent.feed(BlogContent.load(settings.blog_directory))
  end

  ['/blog/:slug', '/blog/:slug/'].each do |path|
    get path do
      @post = blog_posts.find { |post| post.slug == params[:slug] }
      halt 404, 'Post not found' unless @post
      @subtitle = @post.title
      @meta_description = @post.summary
      unless @post.draft
        @canonical_url = @post.url
        if @post.social_image_alt
          directory = "/images/blog/#{@post.slug}"
          %w[social-2x.png social.png].each do |filename|
            next unless File.file?(File.join(settings.public_folder, directory, filename))

            @social_image = "#{BlogContent::SITE_URL}#{directory}/#{filename}"
            @social_dimensions = filename == 'social-2x.png' ? [2400, 1254] : [1200, 627]
            break
          end
        end
      end
      @active = :blog
      if @post.draft
        headers 'X-Robots-Tag' => 'noindex, nofollow', 'Cache-Control' => 'no-store'
      end
      haml :blog_post
    end
  end

  get '/' do
    haml :index
  end
end
