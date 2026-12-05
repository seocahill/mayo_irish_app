require "test_helper"

class WordLocatorTest < ActiveSupport::TestCase
  test "matches Irish or English, with counts" do
    item = vocabulary_items(:dog)
    QuizQuestion.create!(lesson: item.lesson, source: item, direction: "ga_en", prompt: "madra", answer: "dog", distractors: [])

    match = WordLocator.new(" DOG ").matches.sole
    assert_equal item, match.item
    assert_equal 1, match.quiz_questions
    assert_equal 0, match.listening_clips
    assert_not match.has_recording
  end

  test "says how learners are reviewing a word, counting only approved non-admins" do
    item = vocabulary_items(:dog)
    ga = QuizQuestion.create!(lesson: item.lesson, source: item, direction: "ga_en", prompt: "madra", answer: "dog", distractors: [])
    en = QuizQuestion.create!(lesson: item.lesson, source: item, direction: "en_ga", prompt: "dog", answer: "madra", distractors: [])
    plural = QuizQuestion.create!(lesson: item.lesson, source: item, direction: "plural", prompt: "madra", answer: "madraí", distractors: [])
    known = { fsrs_state: QuizReview::REVIEW_STATE, stability: QuizReview::KNOWN_STABILITY }

    # two knows both directions of the meaning: known.
    QuizReview.create!(user: users(:two), quiz_question: ga, times_correct: 3, times_wrong: 1, **known)
    QuizReview.create!(user: users(:two), quiz_question: en, times_correct: 2, **known)
    # newcomer knows one direction only: reviewing, not known.
    QuizReview.create!(user: users(:newcomer), quiz_question: ga, times_correct: 1, times_wrong: 2, **known)
    # Plural cards, admins and unapproved users don't count.
    QuizReview.create!(user: users(:newcomer), quiz_question: plural, times_wrong: 5)
    QuizReview.create!(user: users(:admin), quiz_question: ga, times_wrong: 4, **known)
    QuizReview.create!(user: users(:one), quiz_question: ga, times_wrong: 4)

    match = WordLocator.new("madra").matches.sole
    assert_equal 2, match.reviewing
    assert_equal 1, match.known_by
    assert_equal 9, match.answers
    assert_equal 3, match.misses
  end

  test "a word nobody reviews has zero review counts" do
    match = WordLocator.new("madra").matches.sole
    assert_equal [ 0, 0, 0, 0 ], [ match.reviewing, match.known_by, match.answers, match.misses ]
  end

  test "matches part of an Irish word" do
    assert_equal [ vocabulary_items(:dog) ], WordLocator.new("adr").matches.map(&:item)
  end

  test "a term shorter than two letters finds nothing" do
    locator = WordLocator.new("m")
    assert_not locator.valid?
    assert_empty locator.matches
    assert_empty locator.phrase_lessons
    assert_empty locator.exercise_lessons
  end

  test "wildcards are taken literally" do
    assert_empty WordLocator.new("%_").matches
  end

  test "counts a word's meaning cards, not its plural and genitive cards" do
    item = vocabulary_items(:dog)
    QuizQuestion.create!(lesson: item.lesson, source: item, direction: "ga_en", prompt: "madra", answer: "dog", distractors: [])
    QuizQuestion.create!(lesson: item.lesson, source: item, direction: "plural", prompt: "madra", answer: "dog-pl", distractors: [])
    assert_equal 1, WordLocator.new("dog").matches.sole.quiz_questions
  end

  test "finds grammar rules by title, text, or a section's label or text, earliest lesson first" do
    one = lessons(:one)
    by_title = GrammarRule.create!(lesson: one, number: 2, position: 2, title: "Lenition after mo")
    by_body = GrammarRule.create!(lesson: one, number: 3, position: 3, title: "Possessives", body: "<p>After <b>mo</b> the noun is lenited.</p>")
    by_section = GrammarRule.create!(lesson: one, number: 4, position: 4, title: "Prepositions")
    by_section.grammar_sections.create!(position: 1, label: "Examples", body: "<p>ag mo mháthair</p>")
    GrammarRule.create!(lesson: one, number: 5, position: 5, title: "Numbers", body: "<p>a haon, a dó</p>")

    assert_equal [ by_title, by_body, by_section ], WordLocator.new("mo").grammar_rules
    assert_equal [ by_section ], WordLocator.new("mháthair").grammar_rules
  end

  test "markup in a rule's text doesn't match" do
    GrammarRule.create!(lesson: lessons(:one), number: 2, position: 2, title: "Stress", body: "<p>A <strong>long</strong> vowel</p>")
    assert_empty WordLocator.new("strong").grammar_rules
    assert_equal 1, WordLocator.new("long vowel").grammar_rules.size
  end

  test "lists a rule once however many of its parts match, and says when there are more" do
    rule = GrammarRule.create!(lesson: lessons(:one), number: 2, position: 2, title: "The article an", body: "<p>an fear</p>")
    rule.grammar_sections.create!(position: 1, label: "an + noun", body: "<p>an bhean</p>")
    assert_equal [ rule ], WordLocator.new("an").grammar_rules

    (WordLocator::LIMIT + 1).times { |i| GrammarRule.create!(lesson: lessons(:one), number: 10 + i, position: 10 + i, title: "Verb class #{i}") }
    locator = WordLocator.new("verb class")
    assert_equal WordLocator::LIMIT, locator.grammar_rules.size
    assert locator.more_grammar_rules?
  end

  def clip(irish, english: "a phrase", entry: 1, words: 3, item: vocabulary_items(:dog), **attrs)
    ListeningClip.create!(vocabulary_item: item, abairt_entry_id: entry, irish: irish, english: english,
                          audio_url: "https://clips.test/#{entry}", word_count: words, **attrs)
  end

  test "finds clips that say the word, whichever word they were found for, shortest first" do
    long = clip("tá an madra mór ansin", entry: 1, words: 5)
    short = clip("an madra beag", entry: 2, words: 3)
    hidden = clip("is é an madra", entry: 3, words: 4, status: "hidden")
    clip("bean an tí", entry: 4, words: 3)

    assert_equal [ short, hidden, long ], WordLocator.new("madra").clips
    assert_equal [ long ], WordLocator.new("mór").clips
  end

  test "finds clips by their English and says when there are more" do
    (WordLocator::LIMIT + 1).times { |i| clip("abairt #{i}", english: "the big dog #{i}", entry: 10 + i) }
    locator = WordLocator.new("BIG DOG")
    assert_equal WordLocator::LIMIT, locator.clips.size
    assert locator.more_clips?
    assert_empty WordLocator.new("%_").clips
  end

  def lesson(number) = Lesson.create!(number: number, title: "Lesson #{number}", position: number)

  test "finds lessons whose reading texts, blocks, introduction or vocabulary notes use the word, in lesson order" do
    by_passage = lesson(901).tap { |l| l.text_passages.create!(title: "Scéal", body: "<p>Bhí an <b>madra</b> ag rith.</p>") }
    by_block = lesson(902).tap { |l| l.lesson_blocks.create!(block_type: "text", position: 1, body: "<p>madra</p>") }
    by_intro = lesson(903).tap { |l| l.update!(intro_video_transcript: "Today: madra and more") }
    by_notes = lesson(904).tap { |l| l.update!(vocabulary_notes_content: "<p>Note on <em>madra</em></p>") }
    both = lesson(905).tap { |l| l.update!(intro_video_transcript: "madra"); l.text_passages.create!(title: "T", body: "<p>madra</p>") }

    assert_equal [ by_passage, by_block, by_intro, by_notes, both ], WordLocator.new("madra").text_lessons
    assert_empty WordLocator.new("<b>").text_lessons
    assert_empty WordLocator.new("em>").text_lessons
  end

  test "a lesson's hidden book text, title and grammar don't count as its text" do
    hidden = lesson(906)
    hidden.update_columns(grammar: "scáthán in the raw book text", texts: "scáthán", content_html: "<p>scáthán</p>")
    hidden.update!(title: "Scáthán lesson")
    GrammarRule.create!(lesson: hidden, number: 1, position: 1, title: "scáthán rule")

    assert_empty WordLocator.new("scáthán").text_lessons
    assert_empty WordLocator.new("Scáthán lesson").text_lessons
  end

  test "says when there are more lessons with the word in their text" do
    (WordLocator::LIMIT + 1).times do |i|
      Lesson.create!(number: 800 + i, title: "Extra #{i}", position: 800 + i).text_passages.create!(title: "T", body: "<p>scáthán</p>")
    end
    locator = WordLocator.new("scáthán")
    assert_equal WordLocator::LIMIT, locator.text_lessons.size
    assert locator.more_text_lessons?
  end
end
