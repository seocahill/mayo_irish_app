require "test_helper"

class WhereTaughtControllerTest < ActionDispatch::IntegrationTest
  test "admins see each matching word with its lesson, recording, clips and questions" do
    sign_in_as(users(:admin))
    item = vocabulary_items(:dog)
    item.update!(audio_url: "https://example.org/a.mp3")
    QuizQuestion.create!(lesson: item.lesson, source: item, direction: "ga_en", prompt: "madra", answer: "dog", distractors: [])

    get where_taught_path(q: "madra")

    assert_response :success
    assert_select "#where-taught-item-#{item.id}" do
      assert_select "span[lang=ga]", text: "madra"
      assert_select "a[href='#{lesson_path(item.lesson)}']"
      assert_select "a[href='#{edit_lesson_path(item.lesson)}']"
      assert_select "a#where-taught-abairt-#{item.id}[href='#{abairt_usage_path(q: "madra")}'][data-turbo-prefetch=false]", text: "How Mayo speakers say it"
      assert_select "p", text: /Recorded/
      assert_select "p", text: /No listening clips/
      assert_select "p", text: /1 review question/
      assert_select "#where-taught-reviewing-#{item.id}", text: /No learner is reviewing it yet/
    end
  end

  test "shows how learners are reviewing each word" do
    sign_in_as(users(:admin))
    item = vocabulary_items(:dog)
    card = QuizQuestion.create!(lesson: item.lesson, source: item, direction: "ga_en", prompt: "madra", answer: "dog", distractors: [])
    QuizReview.create!(user: users(:two), quiz_question: card, times_correct: 3, times_wrong: 1,
                       fsrs_state: QuizReview::REVIEW_STATE, stability: QuizReview::KNOWN_STABILITY)
    QuizReview.create!(user: users(:newcomer), quiz_question: card, times_correct: 2)

    get where_taught_path(q: "madra")

    assert_select "#where-taught-reviewing-#{item.id}" do
      assert_select "span", text: "In 2 learners' daily review"
      assert_select "span", text: "known by 1"
      assert_select "span", text: "6 answers in all, 1 missed"
    end
  end

  test "one learner, one answer reads in the singular" do
    sign_in_as(users(:admin))
    item = vocabulary_items(:dog)
    card = QuizQuestion.create!(lesson: item.lesson, source: item, direction: "ga_en", prompt: "madra", answer: "dog", distractors: [])
    QuizReview.create!(user: users(:two), quiz_question: card, times_correct: 1)

    get where_taught_path(q: "madra")

    assert_select "#where-taught-reviewing-#{item.id}" do
      assert_select "span", text: "In 1 learner's daily review"
      assert_select "span", text: "known by 0"
      assert_select "span", text: "1 answer in all, 0 missed"
    end
  end

  test "lists lessons that use the word in a phrase or an exercise" do
    sign_in_as(users(:admin))
    lesson = lessons(:one)
    Phrase.create!(lesson: lesson, irish: "Tá madra agam", english: "I have a dog")
    Exercise.create!(lesson: lesson, number: 99, prompt: "Translate madra", answer: "dog")

    get where_taught_path(q: "madra")

    assert_select "#where-taught-phrase-lessons a[href='#{lesson_path(lesson)}']"
    assert_select "#where-taught-exercise-lessons a[href='#{lesson_path(lesson)}']"
  end

  test "lists the grammar rules that mention the word, linking to the rule in its lesson" do
    sign_in_as(users(:admin))
    rule = GrammarRule.create!(lesson: lessons(:one), number: 2, position: 2, title: "Possessives", body: "<p>mo mhadra</p>")

    get where_taught_path(q: "mhadra")

    assert_select "#where-taught-rule-#{rule.id}" do
      assert_select "a[href='#{lesson_path(lessons(:one), anchor: "grammar-rule-#{rule.id}")}']", text: "Possessives"
    end

    get lesson_path(lessons(:one))
    assert_select "#grammar-rule-#{rule.id}"
  end

  test "marks a rule in a draft lesson and says when only the first rules are shown" do
    sign_in_as(users(:admin))
    draft = Lesson.create!(number: 900, title: "Draft lesson", published: false)
    rule = GrammarRule.create!(lesson: draft, number: 1, position: 1, title: "Verb class draft")
    WordLocator::LIMIT.times { |i| GrammarRule.create!(lesson: lessons(:one), number: 10 + i, position: 10 + i, title: "Verb class #{i}") }

    get where_taught_path(q: "verb class")

    assert_select "#where-taught-grammar-rules li", WordLocator::LIMIT
    assert_select "#where-taught-grammar-rules-more"

    get where_taught_path(q: "verb class draft")
    assert_select "#where-taught-rule-#{rule.id} .chip", text: "Draft"
  end

  test "lists the Mayo speakers' clips that say the word, with the word they were found for" do
    sign_in_as(users(:admin))
    clip = ListeningClip.create!(vocabulary_item: vocabulary_items(:dog), abairt_entry_id: 1, irish: "tá an madra mór", english: "the dog is big",
                                 audio_url: "https://clips.test/1", word_count: 4, speaker_name: "Máire", status: "hidden")

    get where_taught_path(q: "mór")

    assert_select "#where-taught-clip-#{clip.id}" do
      assert_select "a[href='#{listening_clip_path(clip)}'][lang=ga]", text: "tá an madra mór"
      assert_select ".chip", text: "Hidden from learners"
      assert_select "p", text: /Máire/
      assert_select "span[lang=ga]", text: "madra"
      assert_select "a[href='#{lesson_path(lessons(:one))}']"
    end
  end

  test "a clip with no speaker, found for a word in a draft lesson" do
    sign_in_as(users(:admin))
    draft = Lesson.create!(number: 900, title: "Draft lesson", position: 900, published: false)
    item = draft.vocabulary_items.create!(irish: "bord", english: "table", position: 1)
    clip = ListeningClip.create!(vocabulary_item: item, abairt_entry_id: 2, irish: "ar an mbord mór", english: "on the big table",
                                 audio_url: "https://clips.test/2", word_count: 4)

    get where_taught_path(q: "mbord")

    assert_select "#where-taught-clip-#{clip.id}" do
      assert_select ".chip", text: "Draft"
      assert_select "a[href='#{lesson_path(draft)}']"
    end
  end

  test "lists the lessons whose texts use the word" do
    sign_in_as(users(:admin))
    lessons(:one).text_passages.create!(title: "Scéal", body: "<p>Bhí an madra ag rith.</p>")

    get where_taught_path(q: "ag rith")

    assert_select "#where-taught-text-lessons a[href='#{lesson_path(lessons(:one))}']"
  end

  test "an empty page shows only the form, a short or unmatched word says so" do
    sign_in_as(users(:admin))

    get where_taught_path
    assert_response :success
    assert_select "input[name=q]"
    assert_select "#where-taught-words", false

    get where_taught_path(q: "m")
    assert_select "#where-taught-short"

    get where_taught_path(q: "zzqx")
    assert_select "#where-taught-none"
    assert_select "#where-taught-phrase-lessons", text: "None."
    assert_select "#where-taught-grammar-rules", text: "None."
    assert_select "#where-taught-clip-list", text: "None."
    assert_select "#where-taught-text-lessons", text: "None."
  end

  test "looking up writes nothing" do
    sign_in_as(users(:admin))
    assert_no_changes(-> { [ VocabularyItem.count, Phrase.count, QuizQuestion.count, ListeningClip.count, Listen.count ] }) do
      get where_taught_path(q: "madra")
    end
  end

  test "learners cannot open it" do
    sign_in_as(users(:two))
    get where_taught_path(q: "madra")
    assert_redirected_to root_path
  end

  test "signed-out visitors are sent to sign in" do
    get where_taught_path
    assert_redirected_to new_session_path
  end

  test "says when only the first words and lessons are shown, and marks drafts" do
    sign_in_as(users(:admin))
    lessons = (1..(WordLocator::LIMIT + 1)).map do |n|
      lesson = Lesson.create!(number: 200 + n, title: "Extra #{n}", lesson_type: "curriculum", published: n.odd?)
      lesson.vocabulary_items.create!(irish: "capall #{n}", english: "horse")
      lesson.phrases.create!(irish: "Tá capall agam", english: "I have a horse")
      lesson
    end

    get where_taught_path(q: "capall")

    assert_select "[id^=where-taught-item-]", WordLocator::LIMIT
    assert_select "#where-taught-more-words"
    assert_select "#where-taught-phrase-lessons li", WordLocator::LIMIT
    assert_select "#where-taught-phrase-lessons-more"
    assert_select "#where-taught-exercise-lessons-more", false
    assert_select "#where-taught-phrase-lessons li", text: /#{lessons.second.title}.*Draft/m
  end

  test "exactly the limit shows no note" do
    sign_in_as(users(:admin))
    WordLocator::LIMIT.times { |n| lessons(:one).vocabulary_items.create!(irish: "capall #{n}", english: "horse") }

    get where_taught_path(q: "capall")

    assert_select "[id^=where-taught-item-]", WordLocator::LIMIT
    assert_select "#where-taught-more-words", false
  end

  test "the query is shown escaped" do
    sign_in_as(users(:admin))
    get where_taught_path(q: "<b>zz</b>")
    assert_select "#where-taught-none", text: /<b>zz<\/b>/
    assert_select "#where-taught-none b", false
  end
end
