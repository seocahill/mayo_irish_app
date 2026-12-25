require "test_helper"

class SearchTest < ActiveSupport::TestCase
  setup do
    # Fixtures are loaded without callbacks, so build the index from them.
    SearchIndex.rebuild!
    @lesson = lessons(:one)
  end

  test "blank and whitespace queries return nothing" do
    assert_empty Search.new("").results
    assert_empty Search.new("   ").results
    assert_empty Search.new(nil).results
  end

  test "finds vocabulary by English word" do
    titles = Search.new("house").results.map(&:title)
    assert_includes titles, "teach — house"
  end

  test "finds vocabulary by Irish word" do
    titles = Search.new("madra").results.map(&:title)
    assert_includes titles, "madra — dog"
  end

  test "prefix matching finds partial words" do
    titles = Search.new("lea").results.map(&:title)
    assert_includes titles, "leabhar — book"
  end

  test "Irish search is diacritic-insensitive both ways" do
    item = @lesson.vocabulary_items.create!(irish: "fáilte", english: "welcome", position: 99)

    assert_includes Search.new("failte").results.map(&:record_id), item.id,
                    "typing without a fada should match fada content"
    assert_includes Search.new("fáilte").results.map(&:record_id), item.id,
                    "typing with a fada should still match"
  end

  test "results carry the lesson number for linking" do
    result = Search.new("madra").results.find { |r| r.title == "madra — dog" }
    assert_equal @lesson.number, result.lesson_number
  end

  test "snippets highlight matched terms with sentinels" do
    result = Search.new("house").results.find { |r| r.record_type == "VocabularyItem" }
    assert_includes result.snippet, Search::HIGHLIGHT_OPEN
    assert_includes result.snippet, Search::HIGHLIGHT_CLOSE
  end

  test "FTS operators and punctuation in the query are treated as literals" do
    assert_nothing_raised do
      Search.new("AND OR NEAR *").results
      Search.new(%q{"; DROP TABLE search_documents; --}).results
    end
    # The table is still intact after an injection-shaped query.
    assert_operator ApplicationRecord.connection.select_value(
      "SELECT COUNT(*) FROM search_documents"
    ), :>, 0
  end

  test "editing a record updates the index" do
    item = @lesson.vocabulary_items.create!(irish: "ainmhí", english: "beast", position: 98)
    assert_includes Search.new("beast").results.map(&:record_id), item.id

    item.update!(english: "creature")
    assert_includes Search.new("creature").results.map(&:record_id), item.id
    assert_empty Search.new("beast").results.select { |r| r.record_id == item.id },
                 "the old text should no longer match after an edit"
  end

  test "content in draft lessons is hidden unless include_unpublished" do
    draft = Lesson.create!(number: 9300, title: "Draft", position: 9300, published: false)
    item = draft.vocabulary_items.create!(irish: "iomrascáil", english: "wrestling", position: 1)

    # Default (learner) search excludes draft content.
    assert_empty Search.new("wrestling").results.select { |r| r.record_id == item.id }
    # Admin search includes it.
    assert_includes Search.new("wrestling", include_unpublished: true).results.map(&:record_id), item.id
  end

  test "a renumbered draft lesson's content stays hidden" do
    draft = Lesson.create!(number: 9301, title: "Wrestling draft", position: 9301, published: false)
    item = draft.vocabulary_items.create!(irish: "iomrascáil", english: "wrestling", position: 1)
    phrase = draft.phrases.create!(irish: "Tá sé ag iomrascáil", english: "He is wrestling")
    rule = draft.grammar_rules.create!(number: 1, title: "Wrestling rule", position: 1)
    section = rule.grammar_sections.create!(label: "Wrestling section", position: 1)

    draft.update!(number: 9302)
    # Even rows still carrying the old number (from before this fix) stay hidden.
    SearchIndex.connection.execute("UPDATE search_documents SET lesson_number = 9301 WHERE lesson_number = 9302")

    learner_ids = Search.new("wrestling").results.map { |r| [ r.record_type, r.record_id ] }
    [ draft, item, phrase, rule, section ].each do |record|
      assert_not_includes learner_ids, [ record.class.name, record.id ]
    end
    admin_ids = Search.new("wrestling", include_unpublished: true).results.map { |r| [ r.record_type, r.record_id ] }
    assert_includes admin_ids, [ "VocabularyItem", item.id ]
  end

  test "draft matches don't crowd published ones out of learners' results" do
    draft = Lesson.create!(number: 9310, title: "Draft", position: 9310, published: false)
    # The repeated word ranks every draft row above the published one, so on a
    # filter applied after LIMIT the published word would never be reached.
    (Search::MAX_RESULTS + 5).times do |i|
      draft.vocabulary_items.create!(irish: "geansaí #{i}", english: "jumper jumper jumper #{i}", position: i + 1)
    end
    published = @lesson.vocabulary_items.create!(irish: "geansaí olla", english: "woollen jumper", position: 97)

    learner = Search.new("jumper").results
    assert_equal [ [ "VocabularyItem", published.id ] ], learner.map { |r| [ r.record_type, r.record_id ] }
    assert_equal Search::MAX_RESULTS, Search.new("jumper", include_unpublished: true).results.size
  end

  test "renumbering a lesson reindexes its content under the new number" do
    item = @lesson.vocabulary_items.create!(irish: "ainmhí", english: "beast", position: 98)
    rule = @lesson.grammar_rules.create!(number: 98, title: "Beastly rule", position: 98)
    section = rule.grammar_sections.create!(label: "Beastly section", position: 1)

    @lesson.update!(number: 9400)

    numbers = Search.new("beast").results.to_h { |r| [ [ r.record_type, r.record_id ], r.lesson_number ] }
    assert_equal 9400, numbers[[ "VocabularyItem", item.id ]]
    assert_equal 9400, numbers[[ "GrammarRule", rule.id ]]
    assert_equal 9400, numbers[[ "GrammarSection", section.id ]]
  end

  test "table_exists? detects the FTS5 virtual table" do
    assert SearchIndex.table_exists?, "virtual table should be detected via sqlite_master"
  end

  test "rebuild_if_empty! builds only when the index is empty" do
    ApplicationRecord.connection.execute("DELETE FROM search_documents")
    assert_equal 0, SearchIndex.count

    built = SearchIndex.rebuild_if_empty!
    assert built.positive?, "should build when empty"
    assert_equal built, SearchIndex.count

    # Second call is a no-op because the index is now populated.
    assert_nil SearchIndex.rebuild_if_empty!
    assert_equal built, SearchIndex.count
  end

  test "destroying a record removes it from the index" do
    item = @lesson.vocabulary_items.create!(irish: "gealach", english: "moon", position: 97)
    assert_includes Search.new("gealach").results.map(&:record_id), item.id

    item.destroy!
    assert_empty Search.new("gealach").results
  end
end
