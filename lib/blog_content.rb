require 'yaml'
require 'date'
require 'kramdown'
require 'kramdown-parser-gfm'
require 'sanitize'
require 'rss'

module BlogContent
  SITE_URL = 'https://jpdickerson.com'.freeze
  Post = Data.define(:title, :date, :slug, :summary, :draft, :body, :social_image_alt) do
    def path
      "/blog/#{slug}/"
    end

    def url
      "#{SITE_URL}#{path}"
    end

    def html
      rendered = Kramdown::Document.new(body, input: 'GFM', syntax_highlighter: nil,
                                       hard_wrap: false).to_html
      Sanitize.fragment(rendered, Sanitize::Config::RELAXED)
    end
  end

  def self.load(directory, include_drafts: false)
    files = Dir.glob(File.join(directory, '*.md'))
    files += Dir.glob(File.join(directory, 'drafts', '*.md')) if include_drafts
    posts = files.map { |file| parse(file) }
    duplicates = posts.group_by(&:slug).select { |_, group| group.length > 1 }.keys
    raise ArgumentError, "Duplicate blog slugs: #{duplicates.join(', ')}" unless duplicates.empty?

    posts.select { |post| include_drafts || !post.draft }
         .sort_by { |post| [post.date, post.slug] }.reverse
  end

  def self.parse(file)
    source = File.read(file, encoding: 'UTF-8').gsub("\r\n", "\n")
    match = source.match(/\A---\n(.*?)\n---\n(.*)\z/m)
    raise ArgumentError, "#{file}: expected YAML front matter between --- lines" unless match

    metadata = YAML.safe_load(match[1], permitted_classes: [], aliases: false)
    raise ArgumentError, "#{file}: front matter must be a mapping" unless metadata.is_a?(Hash)
    %w[title date slug summary].each do |field|
      unless metadata[field].is_a?(String) && !metadata[field].strip.empty?
        raise ArgumentError, "#{file}: #{field} must be nonempty text (quote the date)"
      end
    end
    unless metadata['date'].match?(/\A\d{4}-\d{2}-\d{2}\z/)
      raise ArgumentError, "#{file}: date must be YYYY-MM-DD"
    end
    date = Date.iso8601(metadata['date'])
    unless metadata['slug'].match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/)
      raise ArgumentError, "#{file}: slug must contain lowercase words separated by hyphens"
    end
    unless [true, false].include?(metadata['draft'])
      raise ArgumentError, "#{file}: draft must be true or false"
    end
    raise ArgumentError, "#{file}: post body must not be empty" if match[2].strip.empty?

    # A file in the local drafts folder can never become public just by changing a flag.
    draft = metadata['draft'] || File.basename(File.dirname(file)) == 'drafts'
    Post.new(title: metadata['title'], date: date, slug: metadata['slug'],
             summary: metadata['summary'], draft: draft, body: match[2],
             social_image_alt: metadata['social_image_alt'])
  rescue Psych::Exception, Date::Error => error
    raise ArgumentError, "#{file}: #{error.message}"
  end

  def self.feed(posts)
    RSS::Maker.make('2.0') do |rss|
      rss.channel.title = "John P. Dickerson's Blog"
      rss.channel.link = "#{SITE_URL}/blog/"
      rss.channel.description = 'Writing by John P. Dickerson.'
      rss.channel.language = 'en'
      posts.reject(&:draft).each do |post|
        rss.items.new_item do |item|
          item.title = post.title
          item.link = post.url
          item.guid.content = post.url
          item.guid.isPermaLink = true
          item.pubDate = Time.utc(post.date.year, post.date.month, post.date.day)
          item.description = post.summary
        end
      end
    end.to_s
  end
end
