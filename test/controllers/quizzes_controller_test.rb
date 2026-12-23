require "test_helper"

class QuizzesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:two)
    @lesson = lessons(:one)
  end

  test "unauthenticated user is redirected to login" do
    get lesson_quiz_path(@lesson)
    assert_redirected_to new_session_path
  end

  test "show generates questions and starts a round" do
    sign_in_as(@user)
    get lesson_quiz_path(@lesson)
    assert_response :success
    assert_operator @lesson.quiz_questions.count, :>, 0
    assert_match(/name="question_id"/, response.body)
  end

  test "a correct answer records a review that is not yet known" do
    sign_in_as(@user)
    get lesson_quiz_path(@lesson)
    question = current_question

    assert_difference -> { QuizReview.count }, 1 do
      post answer_lesson_quiz_path(@lesson), params: { question_id: question.id, choice: question.answer }
    end
    assert_response :success

    review = QuizReview.find_by(user: @user, quiz_question: question)
    assert_not review.known?
    assert_equal 1, review.times_correct
  end

  test "a wrong answer demotes to box 1" do
    sign_in_as(@user)
    get lesson_quiz_path(@lesson)
    question = current_question
    wrong = question.distractors.first

    post answer_lesson_quiz_path(@lesson), params: { question_id: question.id, choice: wrong }
    review = QuizReview.find_by(user: @user, quiz_question: question)
    assert_equal 1, review.box
    assert_not review.known?
  end

  test "finishing the last question renders the summary" do
    sign_in_as(@user)
    # One-question lesson by leaving a single unanswered question due.
    QuizQuestion.sync_for(@lesson)
    @lesson.quiz_questions.offset(1).find_each do |q|
      QuizReview.create!(user: @user, quiz_question: q, box: 5, fsrs_state: 2, stability: 21.0, due_at: 1.year.from_now)
    end

    get lesson_quiz_path(@lesson)
    question = current_question
    post answer_lesson_quiz_path(@lesson), params: { question_id: question.id, choice: question.answer }
    follow_redirect! if response.redirect?
    get lesson_quiz_path(@lesson) # round exhausted -> summary
    assert_match(/Round complete/, response.body)
  end

  test "all-known lesson with nothing due renders the caught-up state" do
    sign_in_as(@user)
    QuizQuestion.sync_for(@lesson)
    @lesson.quiz_questions.find_each do |q|
      QuizReview.create!(user: @user, quiz_question: q, box: 5, fsrs_state: 2, stability: 21.0, due_at: 1.year.from_now)
    end

    get lesson_quiz_path(@lesson)
    assert_response :success
    assert_match(/Nothing left to review right now/, response.body)
  end

  test "reset clears the round and returns to the lesson" do
    sign_in_as(@user)
    get lesson_quiz_path(@lesson)
    delete reset_lesson_quiz_path(@lesson)
    assert_redirected_to lesson_path(@lesson)
  end

  private

  # Pulls the current question id out of the rendered quiz form.
  def current_question
    input = response.body[/<input[^>]*name="question_id"[^>]*>/]
    id = input && input[/value="(\d+)"/, 1]
    assert id, "expected a question id in the response"
    QuizQuestion.find(id)
  end

  test "exercise cards stay out of the lesson's word quiz" do
    sign_in_as(@user)
    exercises(:one).update!(answer: "Dia dhuit")
    get lesson_quiz_path(@lesson)
    exercise_question = QuizQuestion.find_by!(source: exercises(:one))
    assert_not_includes session["quiz_round_lesson_#{@lesson.id}"]["ids"], exercise_question.id
  end

  test "the lesson quiz never asks for a plural or genitive" do
    sign_in_as(@user)
    vocabulary_items(:dog).update!(plural: "dog-pl", genitive: "dog-gen", part_of_speech: "noun")
    get lesson_quiz_path(@lesson)
    ids = session.to_h.values.find { |v| v.is_a?(Hash) && v["ids"] }["ids"]
    assert_empty QuizQuestion.where(id: ids).grammar_of_word_cards
  end

  test "a draft lesson's quiz is not found for learners, and builds nothing" do
    draft = Lesson.create!(number: 9400, title: "Draft", position: 9400, published: false)
    draft.vocabulary_items.create!(irish: "focal", english: "word")
    sign_in_as(@user)

    assert_no_difference -> { QuizQuestion.count } do
      get lesson_quiz_path(draft)
    end
    assert_response :not_found

    delete reset_lesson_quiz_path(draft)
    assert_response :not_found
  end

  test "an answer to a round on a lesson since unpublished records nothing" do
    sign_in_as(@user)
    get lesson_quiz_path(@lesson)
    question = current_question
    @lesson.update!(published: false)

    assert_no_difference -> { QuizReview.count } do
      post answer_lesson_quiz_path(@lesson), params: { question_id: question.id, choice: question.answer }
    end
    assert_response :not_found
  end

  test "admins can still try a draft lesson's quiz" do
    draft = Lesson.create!(number: 9401, title: "Draft", position: 9401, published: false)
    draft.vocabulary_items.create!(irish: "focal", english: "word")
    sign_in_as(users(:admin))

    get lesson_quiz_path(draft)

    assert_response :success
  end
end
