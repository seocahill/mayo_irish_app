require "test_helper"

class Mcp::WhatLearnersMissTest < ActiveSupport::TestCase
  setup do
    @lesson = lessons(:one)
    @rule = grammar_rules(:one)
    @phrase = @lesson.phrases.create!(irish: "Tá sé fuar", english: "it is cold", source: grammar_sections(:one))
    @plain = @lesson.phrases.create!(irish: "Slán leat", english: "goodbye")
    QuizQuestion.sync_for(@lesson)
    @learner = users(:two)
  end

  def miss(source, times: 3, user: @learner)
    question = QuizQuestion.find_by!(source: source, direction: "ga_en")
    times.times do |n|
      ReviewLog.create!(user: user, quiz_question: question, prompt: question.prompt, correct: n.zero? && times > 3,
                        answered_at: 1.day.ago, box_before: 1, box_after: 1)
    end
  end

  def data(**args) = JSON.parse(Mcp::Tools::WhatLearnersMiss.call(server_context: {}, **args).content.first[:text])

  test "lists the words and phrases learners miss, with figures and the phrase's grammar rule" do
    miss(vocabulary_items(:dog), times: 4)
    miss(@phrase)
    miss(@plain)

    result = data

    assert_equal [ HardWords::DAYS, HardWords::MIN_ANSWERS, false, false ], result.values_at("days", "min_answers", "words_more", "phrases_more")
    assert_equal({ "id" => vocabulary_items(:dog).id, "irish" => "madra", "english" => vocabulary_items(:dog).english,
                   "lesson" => { "number" => @lesson.number, "title" => @lesson.title, "published" => @lesson.published? },
                   "answers" => 4, "misses" => 3, "miss_percent" => 75, "learners" => 1 }, result["words"].sole)
    phrase, plain = result["phrases"].sort_by { |p| p["id"] == @phrase.id ? 0 : 1 }
    assert_equal [ "Tá sé fuar", 3, 3, 100 ], phrase.values_at("irish", "answers", "misses", "miss_percent")
    assert_equal({ "id" => @rule.id, "title" => @rule.title, "lesson" => @lesson.number }, phrase["grammar_rule"])
    assert_nil plain["grammar_rule"]
  end

  test "only words or only phrases" do
    miss(vocabulary_items(:dog))
    miss(@phrase)

    assert_equal [ "days", "min_answers", "words", "words_more" ], data(kind: "words").keys
    assert_equal [ "days", "min_answers", "phrases", "phrases_more" ], data(kind: "phrases").keys
  end

  test "only one lesson's items" do
    other = Lesson.create!(number: 98, title: "Other", lesson_type: "curriculum", published: true)
    word = other.vocabulary_items.create!(irish: "bó", english: "cow")
    QuizQuestion.sync_for(other)
    miss(vocabulary_items(:dog))
    miss(word)

    assert_equal [ "bó" ], data(lesson: 98, kind: "words")["words"].map { |w| w["irish"] }
    assert_equal [ "madra" ], data(lesson: @lesson.number, kind: "words")["words"].map { |w| w["irish"] }
  end

  test "a lesson's items are found even when harder ones elsewhere fill the course-wide list" do
    other = Lesson.create!(number: 97, title: "Hard", lesson_type: "curriculum", published: true)
    words = Array.new(Mcp::Tools::WhatLearnersMiss::LIMIT + 1) { |n| other.vocabulary_items.create!(irish: "focal#{n}", english: "word #{n}") }
    QuizQuestion.sync_for(other)
    words.each { |word| miss(word) }
    miss(vocabulary_items(:dog), times: 4)

    everything = data(kind: "words")
    assert everything["words_more"]
    assert_not_includes everything["words"].map { |w| w["irish"] }, "madra"
    assert_equal [ "madra" ], data(kind: "words", lesson: @lesson.number)["words"].map { |w| w["irish"] }
  end

  test "names no learner and counts no admin" do
    miss(vocabulary_items(:dog))
    miss(@phrase, user: users(:admin))

    text = Mcp::Tools::WhatLearnersMiss.call(server_context: {}).content.first[:text]

    assert_not_includes text, @learner.email_address
    assert_no_match(/"(user|user_id|email|email_address|name)"/, text)
    assert_empty JSON.parse(text)["phrases"]
  end

  test "an unknown lesson or kind is an error" do
    assert Mcp::Tools::WhatLearnersMiss.call(server_context: {}, lesson: 999).error?
    assert Mcp::Tools::WhatLearnersMiss.call(server_context: {}, kind: "genders").error?
  end

  test "it is read-only" do
    assert Mcp::Tools::WhatLearnersMiss.annotations.read_only_hint
  end
end
