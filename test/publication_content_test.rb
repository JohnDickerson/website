ENV['RACK_ENV'] = 'test'
require_relative '../app'
require 'minitest/autorun'
require 'tempfile'

class PublicationContentTest < Minitest::Test
  def load_sections(sections)
    Tempfile.create(['publications', '.yml']) do |file|
      file.write(YAML.dump(sections))
      file.flush
      PublicationContent.load(file.path, Website.bibliography)
    end
  end

  def section
    { 'id' => 'conference', 'label' => 'Conference', 'title' => 'Conference papers',
      'years' => { '2015' => ['Dickerson15:FutureMatch'] } }
  end

  def test_preserves_explicit_order_and_quoted_years
    content = [section, section.merge('id' => 'selected')]
    assert_equal content, load_sections(content)
  end

  def test_bad_keys_report_the_section_and_year
    invalid = section.merge('years' => { '2026' => ['Missing26:Paper'] })
    error = assert_raises(ArgumentError) { load_sections([invalid]) }
    assert_includes error.message, 'conference/2026'
    assert_includes error.message, 'Missing26:Paper'
  end

  def test_duplicate_ids_keys_and_unquoted_years_are_rejected
    assert_raises(ArgumentError) { load_sections([section, section]) }
    invalid = section.merge('years' => { '2015' => ['Dickerson15:FutureMatch'] * 2 })
    assert_raises(ArgumentError) { load_sections([invalid]) }
    invalid = section.merge('years' => { 2015 => ['Dickerson15:FutureMatch'] })
    assert_raises(ArgumentError) { load_sections([invalid]) }
    assert_raises(ArgumentError) { load_sections([]) }
  end
end
