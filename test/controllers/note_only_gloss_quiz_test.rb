require "test_helper"

# The lesson quiz and the daily review never ask a word whose English is only
# an editor's note like "(see this lesson)".
class NoteOnlyGlossQuizTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:two)
    @lesson = lessons(:one)
    @note = @lesson.vocabulary_items.create!(irish: "go bhfuil", english: "(see this lesson)", position: 50)
    QuizQuestion.sync_for(@lesson)
    @note_cards = QuizQuestion.where(source: @note).pluck(:id)
    sign_in_as(@user)
  end

  test "the lesson quiz leaves the note out of its round" do
    get lesson_quiz_path(@lesson)

    ids = session["quiz_round_lesson_#{@lesson.id}"]["ids"]
    assert_not_empty ids
    assert_empty ids & @note_cards
  end

  test "a due review on a note is not drawn into the daily review" do
    card = QuizQuestion.find(@note_cards.first)
    QuizReview.create!(user: @user, quiz_question: card, box: 2, fsrs_state: 2, stability: 1.0, difficulty: 5.0, due_at: 2.days.ago)

    get review_path

    ids = session[ReviewsController::ROUND_KEY]&.fetch("ids").to_a
    assert_not_empty ids, "new words still make a round"
    assert_empty ids & @note_cards
  end

  test "a card that becomes a note after a quiz round began is dropped from it" do
    word = @lesson.vocabulary_items.create!(irish: "ann", english: "there", position: 51)
    get lesson_quiz_path(@lesson)
    key = "quiz_round_lesson_#{@lesson.id}"
    cards = QuizQuestion.where(source: word).pluck(:id)
    assert_equal cards.sort, (session[key]["ids"] & cards).sort, "the whole lesson fits in one round"

    word.update!(english: "(see this lesson)")
    get lesson_quiz_path(@lesson)

    assert_response :success
    assert_empty session[key]["ids"] & cards
    assert_not_includes cards, current_question_id
  end

  test "the learner page counts out of the words that can be known" do
    admin = users(:admin)
    @lesson.quiz_questions.where(source: vocabulary_items(:dog)).find_each do |card|
      QuizReview.create!(user: @user, quiz_question: card, box: 3, fsrs_state: 2, stability: 30.0)
    end
    sign_in_as(admin)

    get learner_path(@user)

    assert_response :success
    assert_match "1/#{@lesson.vocabulary_items.count - 1}", response.body
  end

  test "the lesson page and the course list count out of the words that can be known" do
    to_know = @lesson.vocabulary_items.count - 1

    get lesson_path(@lesson)
    assert_select ".tabular-nums", text: "0/#{to_know}"

    @lesson.quiz_questions.where(source: vocabulary_items(:dog)).find_each do |card|
      QuizReview.create!(user: @user, quiz_question: card, box: 3, fsrs_state: 2, stability: 30.0)
    end
    get lessons_path
    assert_select "[title=?]", "1/#{to_know} words known"
  end

  private

  def current_question_id
    response.body[/<input[^>]*name="question_id"[^>]*value="(\d+)"/, 1]&.to_i
  end
end
