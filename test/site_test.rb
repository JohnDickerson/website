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

  %w[/ /research /blog /pubs /industry /lab /side_projects /service].each do |path|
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

  def test_recent_publications_have_paper_links_and_correct_sections
    get '/pubs'
    doc = Nokogiri::HTML(last_response.body)
    {
      'conference' => ['Syllabus: Portable Curricula', 'https://rlj.org/papers/sullivan2025syllabus', '2025'],
      'journals' => ['Large language models that replace human participants', 'https://doi.org/10.1038/s42256-025-00986-z', '2025'],
      'workshop' => ["Who's Thinking?", 'https://doi.org/10.48550/arXiv.2303.06223', '2023'],
      'preprints' => ['Who Should Know What?', 'https://arxiv.org/abs/2611.07667', '2026']
    }.each do |section, (title, url, year)|
      table = doc.at_css("a[name='#{section}']").parent
      row = table.css('tbody tr').find { |tr| tr.text.include?(title) }
      refute_nil row, title
      assert_equal year, row.css('td')[2].text.strip
      assert_includes row.css('a').map { |a| a['href'] }, url
    end
    assert_equal 1, doc.css('tbody tr').count { |tr| tr.text.include?('Planning to Fairly Allocate:') }
    assert_equal 1, doc.css('tbody tr').count { |tr| tr.text.include?('Syllabus:') }
  end

  def test_publication_urls_reject_non_web_schemes_and_credentials
    helper = Object.new.extend(BibliographyHelpers)
    ['javascript:alert(1)', 'data:text/html,test', '//example.org/paper',
     'https://user:secret@example.org/paper', 'https://bad url', ''].each do |url|
      assert_nil helper.publication_url(url)
    end
    assert_equal 'https://example.org/paper?a=1&b=2',
                 helper.publication_url('https://example.org/paper?a=1&b=2')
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
