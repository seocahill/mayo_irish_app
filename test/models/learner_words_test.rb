require "test_helper"

class LearnerWordsTest < ActiveSupport::TestCase
  setup do
    @user = users(:two)
    @lesson = lessons(:one)
    QuizQuestion.sync_for(@lesson)
  end

  def cards(item) = QuizQuestion.meaning_cards.where(source: item)

  def know(item, user: @user)
    cards(item).find_each { |q| QuizReview.create!(user: user, quiz_question: q, box: 3, fsrs_state: QuizReview::REVIEW_STATE, stability: 7.0) }
  end

  def start(item, card_count: 1)
    cards(item).limit(card_count).each { |q| QuizReview.create!(user: @user, quiz_question: q, box: 1, fsrs_state: 1, stability: 1.0) }
  end

  test "lists known words and words on their way, by the same bar as Today's words known" do
    know(vocabulary_items(:house))
    know(vocabulary_items(:dog))
    start(vocabulary_items(:water))
    # Half known: one meaning card known, the other only started.
    first, second = cards(vocabulary_items(:book)).to_a
    QuizReview.create!(user: @user, quiz_question: first, box: 3, fsrs_state: QuizReview::REVIEW_STATE, stability: 30.0)
    QuizReview.create!(user: @user, quiz_question: second, box: 1, fsrs_state: 1, stability: 1.0)
    know(vocabulary_items(:water), user: users(:admin))

    words = LearnerWords.new(@user)
    group = words.groups.sole

    assert_equal @lesson, group.lesson
    assert_equal %w[madra teach], group.known.map { |w| w.item.irish }
    assert_equal %w[uisce leabhar], group.learning.map { |w| w.item.irish }
    assert_equal 4, group.total
    assert_equal [ 2, 2 ], [ words.known_count, words.learning_count ]
    assert_equal DailyPath.new(@user).known_words, words.known_count
  end

  test "a word whose English is only a note is never listed" do
    item = vocabulary_items(:dog)
    know(item)
    item.update_columns(english: "(see this lesson)")

    assert_empty LearnerWords.new(@user).groups
  end

  test "a lesson since unpublished drops out" do
    know(vocabulary_items(:dog))
    @lesson.update_columns(published: false)

    assert_empty LearnerWords.new(@user).groups
  end

  test "lessons come in course order" do
    earlier = Lesson.create!(number: 2, title: "Earlier", position: 0, published: true)
    earlier.vocabulary_items.create!(irish: "bord", english: "table", position: 1)
    QuizQuestion.sync_for(earlier)
    know(vocabulary_items(:dog))
    know(earlier.vocabulary_items.first)

    assert_equal [ earlier, @lesson ], LearnerWords.new(@user).groups.map(&:lesson)
  end

  test "a word reviewed only for its gender or plural isn't listed" do
    item = vocabulary_items(:dog)
    item.update!(part_of_speech: "noun", plural: "madraí")
    QuizQuestion.sync_for(@lesson)
    QuizQuestion.grammar_of_word_cards.where(source: item).find_each do |q|
      QuizReview.create!(user: @user, quiz_question: q, box: 3, fsrs_state: QuizReview::REVIEW_STATE, stability: 30.0)
    end

    assert QuizReview.where(user: @user).exists?
    assert_empty LearnerWords.new(@user).groups
  end

  test "nothing reviewed lists nothing" do
    assert_empty LearnerWords.new(@user).groups
    assert_equal 0, LearnerWords.new(@user).known_count
  end
end
