require "test_helper"

# A word whose English is only an editor's note in brackets, like "(see this
# lesson)", has nothing to recall: it is never asked for its meaning and isn't
# counted among the words to know. Nothing stored changes.
class NoteOnlyGlossTest < ActiveSupport::TestCase
  setup do
    @lesson = lessons(:one)
    @note = @lesson.vocabulary_items.create!(irish: "go bhfuil", english: "(see this lesson)", position: 50)
    @name = @lesson.vocabulary_items.create!(irish: "Seán", english: "  (man's name) ", position: 51)
    @gloss = @lesson.vocabulary_items.create!(irish: "ann", english: "there (see this lesson)", position: 52)
    @prefixed = @lesson.vocabulary_items.create!(irish: "máistir", english: "(school) master", position: 53)
    QuizQuestion.sync_for(@lesson)
  end

  test "only English that is wholly one bracketed note counts as a note" do
    assert @note.note_only_english?
    assert @name.note_only_english?
    assert_not @gloss.note_only_english?
    assert_not @prefixed.note_only_english?
    assert_not VocabularyItem.new(english: "(a) (b)").note_only_english?

    assert_equal [ @name.id, @note.id ].sort, VocabularyItem.note_only_english.pluck(:id).sort
    assert_equal VocabularyItem.count - 2, VocabularyItem.recallable.count
  end

  test "the SQL scope and the Ruby check agree on every word" do
    [ "\t(see this lesson)\n", "()", "(a(b))", ")x(", "(a) b", "a (b)", "\f(note)", "(note)\r\n" ].each_with_index do |english, i|
      @lesson.vocabulary_items.create!(irish: "focal#{i}", english: english, position: 60 + i)
    end
    ruby = VocabularyItem.all.select(&:note_only_english?).map(&:id).sort
    assert_equal ruby, VocabularyItem.note_only_english.pluck(:id).sort
  end

  test "meaning cards for a note are kept but left out of what is asked" do
    note_cards = QuizQuestion.where(source: @note, direction: QuizQuestion::DIRECTIONS)
    assert_equal 2, note_cards.count, "the cards are still built and kept"

    answerable = QuizQuestion.still_answerable
    note_cards.each { |card| assert_not_includes answerable, card }
    QuizQuestion.where(source: @gloss).each { |card| assert_includes answerable, card }
    QuizQuestion.where(source: @prefixed).each { |card| assert_includes answerable, card }
  end

  test "a note's gender and plural cards are still asked" do
    @note.update!(part_of_speech: "noun", gender: "f", plural: "x")
    QuizQuestion.sync_for(@lesson)

    asked = QuizQuestion.still_answerable.where(source: @note).pluck(:direction).sort
    assert_equal [ "gender", "plural" ], asked
  end

  test "a note is never offered as a wrong English answer, though its Irish can be" do
    @lesson.quiz_questions.destroy_all
    QuizQuestion.sync_for(@lesson)

    english = @lesson.quiz_questions.where(source_type: "VocabularyItem", direction: "ga_en").flat_map(&:distractors)
    assert_not_includes english, "(see this lesson)"
    assert_not_includes english, "  (man's name) "
    irish = @lesson.quiz_questions.where(source_type: "VocabularyItem", direction: "en_ga").flat_map(&:distractors)
    assert irish.include?("go bhfuil") || irish.include?("Seán"), "Irish distractors still draw on every word"
  end

  test "a note missed often is not listed as a tricky word" do
    user = users(:two)
    card = QuizQuestion.find_by(source: @note, direction: "ga_en")
    real = QuizQuestion.find_by(source: @gloss, direction: "ga_en")
    [ card, real ].each do |q|
      ReviewLog::TRICKY_MISSES.times do
        ReviewLog.create!(user: user, quiz_question: q, prompt: q.prompt, correct: false,
                          answered_at: 1.day.ago, box_before: 1, box_after: 1)
      end
    end

    tricky = ReviewLog.tricky_words_for(user).map(&:source_id)
    assert_includes tricky, @gloss.id
    assert_not_includes tricky, @note.id
  end

  test "words known and the lesson's total leave notes out" do
    user = users(:two)
    words = @lesson.vocabulary_items.count
    assert_equal words - 2, @lesson.progress_for(user).total

    @lesson.quiz_questions.where(source: [ @note, @name ]).find_each do |card|
      QuizReview.create!(user: user, quiz_question: card, box: 3, fsrs_state: 2, stability: 30.0)
    end
    assert_empty @lesson.known_word_ids(user)
    assert_equal 0, Lesson.known_word_counts_for(user).fetch(@lesson.id, 0)
  end

  test "the course total on Today leaves notes out" do
    user = users(:two)
    counted = DailyPath.new(user).course_words
    all_with_cards = QuizQuestion.meaning_cards.where(lesson_id: Lesson.visible_to(user).select(:id))
                                 .distinct.count(:source_id)
    assert_equal all_with_cards - 2, counted
  end
end
