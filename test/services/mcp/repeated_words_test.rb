require "test_helper"

class Mcp::RepeatedWordsTest < ActiveSupport::TestCase
  setup do
    @two = Lesson.create!(number: 2, title: "Lesson Two", position: 2, published: false)
    vocabulary_items(:dog).update!(part_of_speech: "noun", gender: "m", plural: "madraí")
    @repeat = @two.vocabulary_items.create!(irish: "Madra", english: "dog", position: 1,
                                            part_of_speech: "noun", gender: "f", plural: "madraí")
    @twice = @two.vocabulary_items.create!(irish: "ná", english: "nor", position: 2)
    @two.vocabulary_items.create!(irish: "ná", english: "(imperative particle)", position: 3)
  end

  def data(**args) = JSON.parse(Mcp::Tools::RepeatedWords.call(server_context: {}, **args).content.first[:text])

  test "lists each repeated word with every place, repeated meanings first" do
    result = data

    assert_equal [ 2, 1, false ], result.values_at("count", "same_meaning_count", "more")
    madra, na = result["words"]
    assert_equal [ "madra", true, false, [ "gender" ] ], madra.values_at("irish", "same_meaning", "same_lesson", "disagreements")
    assert_equal [ vocabulary_items(:dog).id, @repeat.id ], madra["places"].map { |p| p["id"] }
    assert_equal({ "id" => @repeat.id, "irish" => "Madra", "lesson" => { "number" => 2, "title" => "Lesson Two", "published" => false },
                   "english" => "dog", "part_of_speech" => "noun", "gender" => "f", "plural" => "madraí", "genitive" => nil },
                 madra["places"].last)
    assert_equal [ "ná", false, true ], na.values_at("irish", "same_meaning", "same_lesson")
    assert_equal({ "id" => @twice.id, "irish" => "ná", "lesson" => { "number" => 2, "title" => "Lesson Two", "published" => false },
                   "english" => "nor", "part_of_speech" => nil }, na["places"].first)
  end

  test "only words that repeat a meaning, or only those in one lesson" do
    assert_equal [ "madra" ], data(same_meaning_only: true)["words"].map { |w| w["irish"] }
    assert_equal [ "madra" ], data(lesson: 1)["words"].map { |w| w["irish"] }
    assert_equal [ "madra", "ná" ], data(lesson: 2)["words"].map { |w| w["irish"] }
    assert_equal [ "madra" ], data(lesson: 2, same_meaning_only: true)["words"].map { |w| w["irish"] }
  end

  test "lists #{Mcp::Tools::RepeatedWords::LIMIT} words at most and says there are more" do
    (Mcp::Tools::RepeatedWords::LIMIT + 1).times do |n|
      @two.vocabulary_items.create!(irish: "focal#{n}", english: "word", position: 10 + 2 * n)
      @two.vocabulary_items.create!(irish: "focal#{n}", english: "word", position: 11 + 2 * n)
    end

    result = data

    assert_equal [ Mcp::Tools::RepeatedWords::LIMIT + 3, true ], result.values_at("count", "more")
    assert_equal Mcp::Tools::RepeatedWords::LIMIT, result["words"].size
  end

  test "says so for a lesson that doesn't exist" do
    response = Mcp::Tools::RepeatedWords.call(server_context: {}, lesson: 99)

    assert response.error?
    assert_equal "There is no lesson 99.", response.content.first[:text]
  end

  test "it is on the server and read-only" do
    assert_includes Mcp::Server::TOOLS, Mcp::Tools::RepeatedWords
    assert Mcp::Tools::RepeatedWords.annotations_value.read_only_hint
  end
end
