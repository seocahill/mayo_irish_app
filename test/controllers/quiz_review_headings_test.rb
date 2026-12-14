require "test_helper"

# The lesson quiz and the daily review give each question and result one
# heading, and mark the Irish side as Irish (lang="ga"), so a screen reader
# reaches the question first and reads it in the right language (#403).
class QuizReviewHeadingsTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:two)
    @lesson = lessons(:one)
    QuizQuestion.sync_for(@lesson)
    sign_in_as(@user)
  end

  test "a quiz question is the page's one heading, and each side has its language" do
    get lesson_quiz_path(@lesson)
    question = question_on_page

    assert_select "h1", count: 1
    assert_select "h1[lang=?]", question.prompt_lang, text: question.prompt
    assert_select "button[name=choice]", minimum: 2
    assert_select "button[name=choice]:not([lang=?])", question.answer_lang, count: 0
  end

  test "a quiz result is the heading, the Irish is marked, and Next has focus" do
    get lesson_quiz_path(@lesson)
    question = question_on_page
    wrong = (question.choices - [ question.answer ]).first

    post answer_lesson_quiz_path(@lesson), params: { question_id: question.id, choice: wrong }

    assert_select "h1", count: 1, text: I18n.t("quizzes.answer.not_quite")
    assert_select "span.line-through[lang=?]", question.answer_lang, text: wrong
    assert_select "span[lang=?]", question.prompt_lang, text: question.prompt
    assert_select "span[lang=?]", question.answer_lang, text: question.answer
    assert_select "a[autofocus][aria-describedby=answer-result][href=?]", lesson_quiz_path(@lesson)
  end

  test "a review multiple-choice card is one heading with the prompt in its language" do
    get review_path
    question = question_on_page

    assert_select "h1", count: 1
    assert_select "h1[lang=?]", question.prompt_lang, text: question.prompt
    assert_select "h1 audio", count: 0
    assert_select "button[name=choice]", minimum: 2
    assert_select "button[name=choice]:not([lang=?])", question.answer_lang, count: 0
  end

  test "a review answer is the heading and Next has focus" do
    get review_path
    question = question_on_page

    post answer_review_path, params: { question_id: question.id, choice: question.answer }

    assert_select "h1", count: 1, text: I18n.t("reviews.answer.well_done")
    assert_select "span[lang=?]", question.answer_lang, text: question.answer
    assert_select "a[autofocus][aria-describedby=answer-result][href=?]", review_path
    assert_select "h1#answer-result"
  end

  test "a Say it card with an Irish prompt and no recording has the Irish as its heading" do
    question = @lesson.quiz_questions.find_by!(direction: "ga_en")
    due(question)

    with_abair_key(nil) { get review_path }

    assert_select "h1", count: 1
    assert_select "h1[lang=ga]", text: question.prompt
    assert_select "[data-reveal-target=hidden] span[lang=en]", text: question.answer
  end

  test "a noun-form card's heading names the word in Irish" do
    dog = vocabulary_items(:dog)
    dog.update!(plural: "madraí", gender: nil)
    due(QuizQuestion.find_by!(source: dog, direction: "plural"))

    get review_path

    assert_select "[data-testid=noun-form-card]"
    assert_select "h1", count: 1
    assert_select "h1 [lang=ga]", text: "madra"
  end

  test "an exercise card's prompt is the heading, and its self-rated answer page has one heading" do
    exercises(:one).update!(answer: "Dia dhuit")
    get review_path # an answered exercise's card is made when a round is drawn
    delete reset_review_path
    question = QuizQuestion.find_by!(source: exercises(:one))
    due(question)

    get review_path

    assert_select "[data-testid=exercise-card]"
    assert_select "h1", count: 1, text: question.prompt

    post answer_review_path, params: { question_id: question.id, rating: "again" }

    assert_select "h1#answer-result", count: 1, text: I18n.t("reviews.answer.not_quite")
    assert_select "h1", count: 1
  end

  test "a Say it card's prompt is the heading and its Irish answer is marked" do
    question = @lesson.quiz_questions.find_by!(direction: "en_ga")
    due(question)

    get review_path

    assert_select "h1", count: 1
    assert_select "h1[lang=en]", text: question.prompt
    assert_select "[data-reveal-target=hidden] span[lang=ga]", text: question.answer
  end

  test "a Say it card that starts with the recording has its instruction as the heading" do
    question = @lesson.quiz_questions.find_by!(direction: "ga_en")
    question.source.update!(audio_url: "https://example.com/a.mp3")
    due(question)

    get review_path

    assert_select "h1", count: 1
    assert_select "h1", text: I18n.t("reviews.show.say_it_listen")
    assert_select "p[hidden][lang=ga]", text: question.prompt
  end

  test "a gender card's heading is the word alone, without its recording" do
    dog = vocabulary_items(:dog)
    dog.update!(part_of_speech: "noun", audio_url: "https://example.com/madra.mp3")
    gender = QuizQuestion.find_or_create_by!(source: dog, direction: "gender") { |q| q.lesson = @lesson; q.prompt = dog.irish; q.answer = dog.gender }
    QuizReview.where(user: @user).delete_all
    due(gender)

    get review_path

    assert_select "[data-testid=gender-card]"
    assert_select "h1", count: 1
    assert_select "h1[lang=ga]", text: "madra"
    assert_select "h1 audio", count: 0
  end

  private

  def question_on_page
    input = response.body[/<input[^>]*name="question_id"[^>]*>/]
    id = input && input[/value="(\d+)"/, 1]
    assert id, "expected a question on the page"
    QuizQuestion.find(id)
  end

  # Due now, answered right before, and the only card waiting.
  def due(question)
    QuizReview.where(user: @user).where.not(quiz_question: question).delete_all
    QuizReview.create!(user: @user, quiz_question: question, box: 2, fsrs_state: 2, stability: 1.0, difficulty: 5.0,
                       times_correct: 1, last_reviewed_at: 2.days.ago, due_at: 1.hour.ago)
  end
end
