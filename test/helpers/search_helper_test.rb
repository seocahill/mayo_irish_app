require "test_helper"

class SearchHelperTest < ActionView::TestCase
  test "highlights matched words and escapes the rest" do
    html = highlighted_snippet("<b>an #{Search::HIGHLIGHT_OPEN}bean#{Search::HIGHLIGHT_CLOSE}</b>")

    assert_includes html, "&lt;b&gt;an "
    assert_includes html, ">bean</mark>"
    assert html.html_safe?
  end

  # The highlight's colours come from the theme tokens, which switch with the
  # light and dark schemes. A fixed palette colour (bg-amber-100) stayed pale in
  # dark mode under the scheme's pale text: contrast 1.06:1 (#378).
  test "the highlight uses the scheme's own colours" do
    mark = Nokogiri::HTML.fragment(highlighted_snippet("#{Search::HIGHLIGHT_OPEN}bean#{Search::HIGHLIGHT_CLOSE}")).at("mark")

    assert_includes mark["class"].split, "text-ink"
    assert mark["class"].split.any? { |klass| klass.start_with?("bg-eist") }
  end
end
