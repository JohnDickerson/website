require 'cgi'
require 'uri'

module BibliographyHelpers

  def get_bib_entry(bib_key)
    bib_hash = {}
    entry = settings.bibliography[bib_key]
    raise KeyError, "Unknown bibliography key: #{bib_key}" unless entry

    # Paper or talk title, minus the {forced capitalization} required for bibtex
    bib_hash[:title] = entry.title.delete "{}"

    # Stacked list of authors separated by linebreaks
    bib_hash[:authors] = entry.author.map { |author| CGI.escapeHTML(author.to_s) }.join('<br/>')
    bib_hash[:authors].gsub! 'Dickerson, John P.', '<strong>Dickerson, John P.</strong>'

    # Is this a first author publication?
    bib_hash[:first_author] = entry.author[0].last == "Dickerson"

    # Publication or talk year
    bib_hash[:year] = entry.type == :unpublished ? "Working" : entry.year

    # :venue will map to a booktitle or
    bib_hash[:venue] = ""
    if not entry.booktitle.nil? then # conference
      bib_hash[:venue] += entry.booktitle.to_s
    elsif not entry.journal.nil? then # journal
      bib_hash[:venue] += entry.journal.to_s
    elsif not entry.publisher.nil? then # book
      bib_hash[:venue] += entry.publisher.to_s
    end

    if not entry.note.nil? then
      bib_hash[:venue] += (bib_hash[:venue].empty? ? "" : ". ") + entry.note.to_s
    end
    bib_hash[:venue].delete! "{}"

    bib_hash[:url] = publication_url(entry[:url])

    # Absolute filepath to pdf link (MAY NOT EXIST, check elsewhere)
    bibkey_link = bib_key_to_link(bib_key)
    bib_hash[:pdfpath] = "/pubs/#{bibkey_link}.pdf"
    bib_hash[:pdflink] = "<a id=\"#{bibkey_link}\" href=\"/pubs/#{bibkey_link}.pdf\">pdf</a>"

    # Google Analytics click tracking
    bib_hash[:ga_track] = "<script type='text/javascript'>" + ga_event_tracking(bibkey_link, "/pubs/#{bibkey_link}.pdf") + "</script>"
    return bib_hash
  end


  # Only web URLs may become paper links; bibliography data is not executable HTML.
  def publication_url(value)
    url = value.to_s.strip
    uri = URI.parse(url)
    url if %w[http https].include?(uri.scheme) && uri.host && !uri.userinfo
  rescue URI::InvalidURIError
    nil
  end

  # Takes an array of string keys into a .bib file and returns an HTML
  # list of their citations, formatted via cite_to_link
  def rep_pubs_list(bib_keys, include_links=false)

    bibkey_links = Array.new
    out = "<ul class='list-unstyled'>"
    out += bib_keys.uniq.map do |bib_key|
      bibkey_link = bib_key_to_link(bib_key)
      bibkey_links << bibkey_link   # track links for GA code later
      "<li><span class='glyphicon glyphicon-chevron-right'></span>
#{cite_to_link(bib_key, settings.bibliography[bib_key])} " +
        ((include_links && File.file?(File.join(settings.public_folder, "pubs", "#{bibkey_link}.pdf"))) ? "[<a id=\"#{bibkey_link}\" href=\"/pubs/#{bibkey_link}.pdf\">link</a>]" : "") +
        "</li>"
    end.join
    out += "</ul>\n"

    # Include Google Analytics click tracking
    out += "<script type='text/javascript'>"
    bibkey_links.each{ |bibkey_link|
      out += ga_event_tracking(bibkey_link, "/pubs/#{bibkey_link}.pdf") + "\n"
    }
    out += "</script>"
  end

  # Google Analytics event tracking via JQuery
  def ga_event_tracking(element_name, desc)
    return "$('\##{element_name}').on('click', function() {ga('send', 'event', 'button', 'click', '#{desc}');});"
  end

  # Processes a bibtex entry into a human-readable string, and removes all {s and }s.
  def cite_to_link(bib_key, bib_struct)
    raise KeyError, "Unknown bibliography key: #{bib_key}" unless bib_struct

    entry = get_bib_entry(bib_key)
    authors = CGI.escapeHTML(bib_struct.author.to_s)
    title = CGI.escapeHTML(entry[:title])
    venue = CGI.escapeHTML(entry[:venue])
    year = CGI.escapeHTML(entry[:year].to_s)
    "#{authors}. <strong>#{title}</strong>. #{venue} (#{year})."
  end

  # Translate a bib_key that looks like "NameYear:Title" into a URL
  def bib_key_to_link(bib_key)
    bib_key.downcase.delete(':')
  end

end
