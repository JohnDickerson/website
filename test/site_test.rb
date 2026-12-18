ENV['RACK_ENV'] = 'test'
# Load the legacy BibTeX parser before Minitest enables deprecation warnings.
require_relative '../app'
require 'minitest/autorun'
require 'rack/test'
require 'nokogiri'

class SiteTest < Minitest::Test
  include Rack::Test::Methods

  def app
    Website
  end

  %w[/ /research /pubs /industry /lab /side_projects /service].each do |path|
    define_method("test_page_#{path.tr('/', '_')}") do
      [path, ("#{path}/" unless path == '/')].compact.each do |url|
        get url
        assert_equal 200, last_response.status, "#{url}: #{last_response.body[0, 500]}"
        assert_includes last_response.content_type, 'text/html'
        assert_equal 1, last_response.body.scan(/<!DOCTYPE html>/i).length, url
        assert_includes last_response.body, 'John P. Dickerson'
        refute_includes last_response.body, '&lt;ul'
        refute_includes last_response.body, '&lt;strong&gt;'
      end
    end
  end

  def test_publication_pdf_links_resolve
    %w[/pubs /research /side_projects].each do |page|
      get page
      links = Nokogiri::HTML(last_response.body).css('a[href]').map { |a| a['href'] }
      pdfs = links.grep(%r{\A/pubs/.*\.pdf\z}).uniq
      refute_empty pdfs, page
      pdfs.each do |pdf|
        get pdf
        assert_equal 200, last_response.status, pdf
        assert_equal 'application/pdf', last_response.content_type, pdf
        assert last_response.body.start_with?('%PDF-'), pdf
      end
    end
  end

  def test_missing_paper_is_a_real_404
    get '/pubs/nonexistent-paper.pdf'
    assert_equal 404, last_response.status
  end

  def test_citations_are_rendered_as_text
    get '/research'
    assert_includes last_response.body, 'FutureMatch'
    refute_includes last_response.body, 'citation-key'
  end
end
