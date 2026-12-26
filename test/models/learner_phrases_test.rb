require "test_helper"

class LearnerPhrasesTest < ActiveSupport::TestCase
  setup do
    @user = users(:two)
    @lesson = lessons(:one)
    @fine = @lesson.phrases.create!(irish: "Tá sé go breá", english: "It is fine", position: 2)
    @home = @lesson.phrases.create!(irish: "Slán abhaile", english: "Safe home", position: 1)
    @hello = @lesson.phrases.create!(irish: "Dia dhuit", english: "hello", position: 3)
    QuizQuestion.sync_for(@lesson)
  end

  def cards(phrase) = QuizQuestion.phrase_cards.where(source: phrase)

  def know(phrase, user: @user)
    cards(phrase).find_each { |q| QuizReview.create!(user: user, quiz_question: q, box: 3, fsrs_state: QuizReview::REVIEW_STATE, stability: QuizReview::KNOWN_STABILITY) }
  end

  def start(phrase)
    QuizReview.create!(user: @user, quiz_question: cards(phrase).first, box: 1, fsrs_state: 1, stability: 1.0)
  end

  def milestone_value = Milestones.new(@user, known_words: 0).strands.find { |s| s.key == :phrases }.value

  test "lists known phrases and phrases on their way, by the same bar as Today's phrases known" do
    know(@fine)
    # Known one way round only: still on its way.
    ga_en, en_ga = cards(@home).order(:direction).to_a
    QuizReview.create!(user: @user, quiz_question: ga_en, box: 3, fsrs_state: QuizReview::REVIEW_STATE, stability: 30.0)
    QuizReview.create!(user: @user, quiz_question: en_ga, box: 1, fsrs_state: 1, stability: 1.0)
    know(@hello, user: users(:admin))

    phrases = LearnerPhrases.new(@user)
    group = phrases.groups.sole

    assert_equal @lesson, group.lesson
    assert_equal [ @fine ], group.known.map(&:phrase)
    assert_equal [ @home ], group.learning.map(&:phrase)
    assert_equal 3, group.total
    assert_equal [ 1, 1 ], [ phrases.known_count, phrases.learning_count ]
    assert_equal milestone_value, phrases.known_count
  end

  test "a phrase known but not yet stable is on its way" do
    cards(@fine).find_each { |q| QuizReview.create!(user: @user, quiz_question: q, box: 3, fsrs_state: QuizReview::REVIEW_STATE, stability: 3.0) }

    phrases = LearnerPhrases.new(@user)

    assert_equal [ @fine ], phrases.groups.sole.learning.map(&:phrase)
    assert_equal 0, phrases.known_count
    assert_equal milestone_value, phrases.known_count
  end

  test "phrases on their way come in lesson order" do
    start(@hello)
    start(@fine)
    start(@home)

    assert_equal [ @home, @fine, @hello ], LearnerPhrases.new(@user).groups.sole.learning.map(&:phrase)
  end

  test "a lesson since unpublished drops out" do
    know(@fine)
    @lesson.update_columns(published: false)

    assert_empty LearnerPhrases.new(@user).groups
  end

  test "lessons come in course order" do
    earlier = Lesson.create!(number: 2, title: "Earlier", position: 0, published: true)
    phrase = earlier.phrases.create!(irish: "Tá sé fuar", english: "it is cold")
    QuizQuestion.sync_for(earlier)
    know(@fine)
    know(phrase)

    assert_equal [ earlier, @lesson ], LearnerPhrases.new(@user).groups.map(&:lesson)
  end

  test "word cards alone list no phrases" do
    QuizQuestion.meaning_cards.where(lesson: @lesson).find_each do |q|
      QuizReview.create!(user: @user, quiz_question: q, box: 3, fsrs_state: QuizReview::REVIEW_STATE, stability: 30.0)
    end

    assert_empty LearnerPhrases.new(@user).groups
  end

  test "nothing reviewed lists nothing" do
    assert_empty LearnerPhrases.new(@user).groups
    assert_equal 0, LearnerPhrases.new(@user).known_count
  end
end
