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

  def miss(source, times: 3, user: @learner, direction: "ga_en")
    question = QuizQuestion.find_by!(source: source, direction: direction)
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
    assert_equal [ "days", "min_answers", "genders", "genders_more" ], data(kind: "genders").keys
    assert_equal [ "days", "min_answers", "noun_forms", "noun_forms_more" ], data(kind: "noun_forms").keys
    assert_equal [ "days", "min_answers", "exercises", "exercises_more" ], data(kind: "exercises").keys
  end

  test "lists all five kinds by default" do
    assert_equal %w[days min_answers words words_more phrases phrases_more genders genders_more noun_forms noun_forms_more
                    exercises exercises_more], data.keys
  end

  test "lists the exercises learners miss, with the prompt and the editor's answer as stored" do
    exercise = exercises(:one)
    exercise.update!(answer: "Dia dhuit")
    QuizQuestion.sync_for(@lesson.reload)
    miss(exercise, times: 4, direction: "en_ga")

    found = data(kind: "exercises")["exercises"].sole

    assert_equal({ "id" => exercise.id, "number" => exercise.number, "prompt" => exercise.prompt, "answer" => "Dia dhuit",
                   "lesson" => { "number" => @lesson.number, "title" => @lesson.title, "published" => @lesson.published? },
                   "answers" => 4, "misses" => 3, "miss_percent" => 75, "learners" => 1 }, found)
    assert_empty data(kind: "words")["words"], "an exercise card is not a word"

    exercise.update!(answer: "")
    assert_equal [ nil, 4 ], data(kind: "exercises")["exercises"].sole.values_at("answer", "answers"),
                 "a removed answer keeps the card and its answers"
  end

  test "only one lesson's exercises" do
    exercise = exercises(:one)
    exercise.update!(answer: "Dia dhuit")
    QuizQuestion.sync_for(@lesson.reload)
    other = Lesson.create!(number: 95, title: "Other", lesson_type: "curriculum", published: true)
    elsewhere = other.exercises.create!(number: 1, prompt: "Say hello", answer: "Haigh", position: 1)
    QuizQuestion.sync_for(other)
    miss(exercise, direction: "en_ga")
    miss(elsewhere, direction: "en_ga")

    assert_equal [ elsewhere.id ], data(lesson: 95, kind: "exercises")["exercises"].map { |e| e["id"] }
    assert_equal [ exercise.id ], data(lesson: @lesson.number, kind: "exercises")["exercises"].map { |e| e["id"] }
  end

  test "lists the genders learners miss, with the gender the word list gives now" do
    dog = vocabulary_items(:dog)
    dog.update!(part_of_speech: "noun", gender: "f") # builds its gender card
    miss(dog, times: 4, direction: "gender")

    gender = data(kind: "genders")["genders"].sole

    assert_equal({ "id" => dog.id, "irish" => "madra", "english" => dog.english,
                   "lesson" => { "number" => @lesson.number, "title" => @lesson.title, "published" => @lesson.published? },
                   "answers" => 4, "misses" => 3, "miss_percent" => 75, "learners" => 1,
                   "marked_noun" => true, "gender" => "feminine" }, gender)
    assert_empty data(kind: "words")["words"], "a gender card is not a word's meaning"

    dog.update!(gender: "m")
    assert_equal [ "masculine", 4, 3 ], data(kind: "genders")["genders"].sole.values_at("gender", "answers", "misses"),
                 "an edited gender keeps its card and its answers"

    dog.update!(part_of_speech: "verb")
    assert_equal [ false, nil ], data(kind: "genders")["genders"].sole.values_at("marked_noun", "gender")
  end

  test "lists each plural and genitive card learners miss, with the form the word list gives now" do
    dog = vocabulary_items(:dog)
    dog.update!(plural: "madraí", genitive: "madra") # builds its plural and genitive cards
    miss(dog, times: 4, direction: "plural")
    miss(dog, direction: "genitive")

    forms = data(kind: "noun_forms")["noun_forms"]

    assert_equal [ [ "genitive", "madra", 3, 100 ], [ "plural", "madraí", 4, 75 ] ],
                 forms.map { |f| f.values_at("form_kind", "form", "answers", "miss_percent") }
    assert_equal [ dog.id, dog.id ], forms.map { |f| f["id"] }

    dog.update!(plural: "madraidh", genitive: "")
    assert_equal [ [ "plural", "madraidh", 4, 3 ] ],
                 data(kind: "noun_forms")["noun_forms"].map { |f| f.values_at("form_kind", "form", "answers", "misses") },
                 "an edited form keeps its card and answers; a removed one drops out"
  end

  test "only one lesson's genders and noun forms" do
    other = Lesson.create!(number: 96, title: "Other", lesson_type: "curriculum", published: true)
    cow = other.vocabulary_items.create!(irish: "bó", english: "cow", part_of_speech: "noun", gender: "f", plural: "ba")
    QuizQuestion.sync_for(other)
    dog = vocabulary_items(:dog)
    dog.update!(part_of_speech: "noun", plural: "madraí")
    [ cow, dog ].each do |word|
      miss(word, direction: "gender")
      miss(word, direction: "plural")
    end

    assert_equal [ "bó" ], data(lesson: 96, kind: "genders")["genders"].map { |w| w["irish"] }
    assert_equal [ "bó" ], data(lesson: 96, kind: "noun_forms")["noun_forms"].map { |w| w["irish"] }
    assert_equal [ "madra" ], data(lesson: @lesson.number, kind: "genders")["genders"].map { |w| w["irish"] }
    assert_equal [ "madra" ], data(lesson: @lesson.number, kind: "noun_forms")["noun_forms"].map { |w| w["irish"] }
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
    exercises(:one).update!(answer: "Dia dhuit")
    QuizQuestion.sync_for(@lesson.reload)
    miss(exercises(:one), user: users(:admin), direction: "en_ga")

    text = Mcp::Tools::WhatLearnersMiss.call(server_context: {}).content.first[:text]

    assert_not_includes text, @learner.email_address
    assert_no_match(/"(user|user_id|email|email_address|name)"/, text)
    assert_empty JSON.parse(text)["phrases"]
    assert_empty JSON.parse(text)["exercises"]
  end

  test "an unknown lesson or kind is an error" do
    assert Mcp::Tools::WhatLearnersMiss.call(server_context: {}, lesson: 999).error?
    assert Mcp::Tools::WhatLearnersMiss.call(server_context: {}, kind: "everything").error?
  end

  test "it is read-only" do
    assert Mcp::Tools::WhatLearnersMiss.annotations.read_only_hint
  end
end
