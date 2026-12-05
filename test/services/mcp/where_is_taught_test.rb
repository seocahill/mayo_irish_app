require "test_helper"

class Mcp::WhereIsTaughtTest < ActiveSupport::TestCase
  def call(word)
    res = Mcp::Tools::WhereIsTaught.call(word: word, server_context: {})
    [ res, (JSON.parse(res.content.first[:text]) unless res.error?) ]
  end

  test "finds a word by Irish or English with its lesson" do
    _, data = call("madra")
    assert_equal "madra", data["matches"].first["irish"]
    assert_equal 1, data["matches"].first["lesson"]["number"]
    _, data = call("DOG")
    assert_equal 1, data["matches"].size
  end

  test "counts quiz questions and phrases" do
    item = vocabulary_items(:dog)
    QuizQuestion.create!(lesson: item.lesson, source: item, direction: "ga_en", prompt: "madra", answer: "dog", distractors: [])
    Phrase.create!(lesson: item.lesson, irish: "Tá madra agam", english: "I have a dog")
    _, data = call("madra")
    assert_equal 1, data["matches"].first["quiz_questions"]
    assert_equal [ 1 ], data["used_in_phrases"].map { |l| l["number"] }
  end

  test "reports how learners are reviewing each word, as counts" do
    item = vocabulary_items(:dog)
    card = QuizQuestion.create!(lesson: item.lesson, source: item, direction: "ga_en", prompt: "madra", answer: "dog", distractors: [])
    QuizReview.create!(user: users(:two), quiz_question: card, times_correct: 1, times_wrong: 2)
    match = call("madra").last["matches"].first
    assert_equal 1, match["learners_reviewing"]
    assert_equal 0, match["learners_who_know_it"]
    assert_equal 3, match["review_answers"]
    assert_equal 2, match["review_misses"]
  end

  test "reports recordings, clips and exercise matches" do
    item = vocabulary_items(:dog)
    assert_not call("madra").last["matches"].first["has_recording"]
    item.update!(audio_url: "https://example.org/a.mp3")
    assert call("madra").last["matches"].first["has_recording"]
    Exercise.create!(lesson: item.lesson, number: 99, prompt: "Translate madra", answer: "dog")
    assert_equal [ 1 ], call("madra").last["used_in_exercises"].map { |l| l["number"] }
  end

  test "lists grammar rules that mention the word, with their lesson" do
    GrammarRule.create!(lesson: lessons(:one), number: 2, position: 2, title: "Possessives", body: "<p>mo mhadra</p>")
    assert_equal [ { "title" => "Possessives", "lesson" => { "number" => 1, "title" => lessons(:one).title } } ],
                 call("mhadra").last["grammar_rules"]
    assert_empty call("zzqx").last["grammar_rules"]
  end

  test "lists clips that say the word, with the word each was found for" do
    listed = ListeningClip.create!(vocabulary_item: vocabulary_items(:dog), abairt_entry_id: 1, irish: "tá an madra mór", english: "the dog is big",
                                   audio_url: "https://clips.test/1", word_count: 4, speaker_name: "Máire")
    clip = call("mór").last["heard_in_clips"].sole
    assert_equal({ "id" => listed.id, "audio_url" => "https://clips.test/1", "irish" => "tá an madra mór", "english" => "the dog is big", "speaker" => "Máire", "hidden" => false,
                   "found_for" => { "irish" => "madra", "lesson" => { "number" => 1, "title" => lessons(:one).title } } }, clip)

    ListeningClip.create!(vocabulary_item: vocabulary_items(:dog), abairt_entry_id: 2, irish: "an madra beag", english: "the small dog",
                          audio_url: "http://insecure.test/2", word_count: 3, status: "hidden")
    hidden = call("beag").last["heard_in_clips"].sole
    assert_equal [ true, nil, nil ], hidden.values_at("hidden", "speaker", "audio_url")
  end

  test "lists lessons whose texts use the word" do
    lessons(:one).text_passages.create!(title: "Scéal", body: "<p>Bhí an madra ag rith.</p>")
    assert_equal [ 1 ], call("ag rith").last["used_in_texts"].map { |l| l["number"] }
  end

  test "rejects blank input and treats wildcards literally" do
    assert call("").first.error?
    _, data = call("%%")
    assert_empty data["matches"]
  end

  test "writes nothing" do
    assert_no_changes(-> { [ VocabularyItem.count, Phrase.count, Lesson.count ] }) { call("madra") }
  end
end
