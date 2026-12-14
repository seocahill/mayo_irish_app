require "test_helper"

class SearchHelperTest < ActionView::TestCase
  include ApplicationHelper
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

  test "a highlighted match that is one of the result's Irish words is marked Irish" do
    o, c = Search::HIGHLIGHT_OPEN, Search::HIGHLIGHT_CLOSE
    html = Nokogiri::HTML.fragment(highlighted_snippet("#{o}fáilte#{c} #{o}welcome#{c}", irish: "Fáilte romhat"))

    assert_equal "ga", html.css("mark")[0]["lang"]
    assert_nil html.css("mark")[1]["lang"]
  end

  test "a word's plural is marked Irish, and a word spelt the same in both languages is not" do
    o, c = Search::HIGHLIGHT_OPEN, Search::HIGHLIGHT_CLOSE
    plural = Nokogiri::HTML.fragment(highlighted_snippet("madra dog #{o}madraí#{c}", irish: "madra", english: "dog"))
    same = Nokogiri::HTML.fragment(highlighted_snippet("#{o}bus#{c} #{o}bus#{c}", irish: "bus", english: "bus"))

    assert_equal "ga", plural.at("mark")["lang"]
    assert same.css("mark").none? { |mark| mark["lang"] }
  end

  test "without an Irish side a match is marked Irish when the course's words say so" do
    o, c = Search::HIGHLIGHT_OPEN, Search::HIGHLIGHT_CLOSE
    html = Nokogiri::HTML.fragment(highlighted_snippet("Seo é an #{o}madra#{c}, the #{o}dog#{c}."))

    assert_equal "ga", html.css("mark")[0]["lang"] # madra is a course word
    assert_nil html.css("mark")[1]["lang"]         # dog is its English
  end

  test "a word's title has its Irish marked and its English left alone" do
    result = Search::Result.new(record_type: "VocabularyItem", title: "bean — woman")

    assert_dom_equal %(<span lang="ga">bean</span> — woman), search_result_title(result)
  end

  test "a phrase's title is all Irish; other titles are left alone" do
    phrase = Search::Result.new(record_type: "Phrase", title: "Dia duit")
    rule = Search::Result.new(record_type: "GrammarRule", title: "The Verb Tá")

    assert_dom_equal %(<span lang="ga">Dia duit</span>), search_result_title(phrase)
    assert_equal "The Verb Tá", search_result_title(rule)
  end
end
