require "test_helper"

class Mcp::RecordingsToReviewTest < ActiveSupport::TestCase
  setup do
    @lesson = lessons(:one)
    @dog = vocabulary_items(:dog)
    @house = vocabulary_items(:house)
  end

  def suggest(item, entry_id, **attrs)
    item.recording_suggestions.create!(abairt_entry_id: entry_id, irish: item.irish, english: "as Abairt has it",
                                       audio_url: "https://abairt.test/#{entry_id}.mp3", **attrs)
  end

  def data(**args) = JSON.parse(Mcp::Tools::RecordingsToReview.call(server_context: {}, lesson: @lesson.number, **args).content.first[:text])

  test "lists each word's waiting suggestions, confirmed ones first, with the speaker and what the recogniser heard" do
    @dog.update!(recordings_searched_at: 1.day.ago)
    unchecked = suggest(@dog, 1, speaker_name: "Speaker B")
    checked = suggest(@dog, 2, check_passed: true, heard: "madra", speaker_name: "Speaker A", speaker_dialect: "erris")
    suggest(@dog, 3, status: "rejected")

    result = data

    assert_equal({ "number" => @lesson.number, "title" => @lesson.title, "published" => @lesson.published? }, result["lesson"])
    assert_equal "/lessons/#{@lesson.number}/recording_suggestions", result["review_page"]
    assert_equal [ 1, 1, 1 ], result.values_at("words_searched", "words_waiting", "checked_waiting")
    dog = result["words"].find { |word| word["id"] == @dog.id }
    assert_equal [ "madra", nil, true ], dog.values_at("irish", "in_use", "searched")
    assert_equal [ checked.id, unchecked.id ], dog["suggestions"].map { |s| s["id"] }
    assert_equal({ "id" => checked.id, "abairt_entry_id" => 2, "irish" => "madra", "english" => "as Abairt has it",
                   "speaker" => { "name" => "Speaker A", "dialect" => "erris" }, "check_passed" => true, "heard" => "madra",
                   "audio_url" => "https://abairt.test/2.mp3" }, dog["suggestions"].first)
    assert_equal({ "name" => "Speaker B", "dialect" => nil }, dog["suggestions"].last["speaker"])
    assert_nil dog["suggestions"].last["heard"]
  end

  test "a word nobody has searched yet says so, and words with their own recording are left out" do
    @house.update!(audio_url: "https://example.test/own.mp3", audio_credit: nil)
    @dog.update!(audio_url: "https://abairt.test/9.mp3", audio_credit: "Speaker C")

    words = data["words"]

    assert_not_includes words.map { |w| w["id"] }, @house.id
    dog = words.find { |word| word["id"] == @dog.id }
    assert_equal [ "Speaker C", false, [] ], dog.values_at("in_use", "searched", "suggestions")
  end

  test "a word with an uploaded recording is left out" do
    @house.audio.attach(io: StringIO.new("RIFF"), filename: "teach.wav", content_type: "audio/wav")

    assert_not_includes data["words"].map { |w| w["id"] }, @house.id
  end

  test "checked_waiting counts each word once" do
    2.times { |n| suggest(@dog, 10 + n, check_passed: true) }

    assert_equal [ 1, 1 ], data.values_at("words_waiting", "checked_waiting")
  end

  test "waiting_only keeps just the words with a suggestion waiting" do
    suggest(@house, 4)

    result = data(waiting_only: true)

    assert_equal [ @house.id ], result["words"].map { |w| w["id"] }
    assert_equal [ 1, 0 ], result.values_at("words_waiting", "checked_waiting")
  end

  test "drafts are included" do
    draft = Lesson.create!(number: 96, title: "Draft lesson", published: false)
    word = draft.vocabulary_items.create!(irish: "focal", english: "word")
    suggest(word, 5)

    result = JSON.parse(Mcp::Tools::RecordingsToReview.call(server_context: {}, lesson: 96).content.first[:text])

    assert_equal false, result.dig("lesson", "published")
    assert_equal [ word.id ], result["words"].map { |w| w["id"] }
  end

  test "an unknown lesson is an error, and the tool only reads" do
    suggest(@dog, 6)

    assert Mcp::Tools::RecordingsToReview.call(server_context: {}, lesson: 999).error?
    assert Mcp::Tools::RecordingsToReview.annotations.read_only_hint
    assert_no_changes -> { [ RecordingSuggestion.pending.count, @dog.reload.recordings_searched_at ] } do
      data
    end
  end
end
