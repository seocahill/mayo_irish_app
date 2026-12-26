require "test_helper"

# Each page names itself in the browser title, before the app's name, so tabs,
# history, the app switcher and screen readers say where you are: learner
# pages since #404, admin pages since #412. Turbo-frame responses don't need one.
class PageTitlesTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:two)
    @lesson = lessons(:one)
  end

  def title = css_select("title").first.text

  test "a lesson, its quiz and a search are titled by what they are" do
    sign_in_as(@user)

    get lesson_path(@lesson)
    assert_equal "#{@lesson.display_title} · Gaeilge Mhaigh Eo", title

    get lesson_quiz_path(@lesson)
    assert_equal "Quiz: Lesson #{@lesson.number} · Gaeilge Mhaigh Eo", title

    get search_path(q: "house")
    assert_equal "Search: house · Gaeilge Mhaigh Eo", title
  end

  test "a quiz question's title doesn't give the answer away" do
    sign_in_as(@user)
    get lesson_quiz_path(@lesson)
    input = response.body[/<input[^>]*name="question_id"[^>]*>/]
    question = QuizQuestion.find(input[/value="(\d+)"/, 1])

    post answer_lesson_quiz_path(@lesson), params: { question_id: question.id, choice: question.answer }

    assert_no_match question.answer, title
    assert_equal "Quiz: Lesson #{@lesson.number} · Gaeilge Mhaigh Eo", title
  end

  test "a review card and its answer are titled Daily review, without the question" do
    sign_in_as(@user)
    get review_path
    input = response.body[/<input[^>]*name="question_id"[^>]*>/]
    question = QuizQuestion.find(input[/value="(\d+)"/, 1])
    assert_equal "Daily review · Gaeilge Mhaigh Eo", title

    post answer_review_path, params: { question_id: question.id, choice: question.answer }

    assert_no_match question.answer, title
    assert_no_match question.prompt, title
    assert_equal "Daily review · Gaeilge Mhaigh Eo", title
  end

  test "no two learner pages share a title" do
    sign_in_as(@user)
    paths = [ root_path, lessons_path, lesson_path(@lesson), lesson_quiz_path(@lesson), review_path, weeks_path, words_path, phrases_path,
              listens_path, search_path, search_path(q: "house"), new_course_question_path, guide_path, devices_path,
              whats_new_path, lesson_chat_path(@lesson), lesson_conversation_path(@lesson), native_questions_path,
              new_onboarding_path, offline_path ]

    titles = paths.to_h do |path|
      get path
      assert_response :success, path
      [ path, title ]
    end

    assert_empty titles.values.tally.select { |_, count| count > 1 }, titles.inspect
    assert titles.values.all? { |t| t.end_with?(" · Gaeilge Mhaigh Eo") }, titles.inspect
  end

  test "a title is escaped once, not twice" do
    sign_in_as(@user)

    get whats_new_path
    assert_equal "What's new · Gaeilge Mhaigh Eo", title

    get search_path(q: "<b>tá</b>")
    assert_equal "Search: <b>tá</b> · Gaeilge Mhaigh Eo", title
    assert_includes response.body, "<title>Search: &lt;b&gt;tá&lt;/b&gt; · Gaeilge Mhaigh Eo</title>"
  end

  test "signed-out pages are titled too" do
    get new_session_path
    assert_equal "Sign in · Gaeilge Mhaigh Eo", title

    get new_password_path
    assert_equal "#{I18n.t("passwords.new.title")} · Gaeilge Mhaigh Eo", title

    get new_registration_path # without an invitation
    assert_equal "#{I18n.t("registrations.invite_only.title")} · Gaeilge Mhaigh Eo", title

    get root_path
    assert_equal "Welcome · Gaeilge Mhaigh Eo", title

    get offline_path
    assert_equal "You're offline · Gaeilge Mhaigh Eo", title
  end

  test "no two admin pages share a title" do
    admin = users(:admin)
    substitution = DialectSubstitution.create!(other_form: "deacair", mayo_form: "doiligh")
    sign_in_as(admin)
    paths = [ course_tools_path, where_taught_path, hard_words_path, hard_phrases_path, hard_exercises_path,
              hard_genders_path, hard_noun_forms_path, hard_clips_path, hard_recordings_path, repeated_words_path,
              learner_questions_path, course_proposals_path, usage_path, learners_path, learner_path(users(:two)),
              vocabulary_gaps_path, flagged_replies_path, dialect_substitutions_path, new_dialect_substitution_path,
              edit_dialect_substitution_path(substitution), new_lesson_path, edit_lesson_path(@lesson),
              lesson_versions_path(@lesson), lesson_listening_clips_path(@lesson),
              lesson_recording_suggestions_path(@lesson) ]

    titles = paths.to_h do |path|
      get path
      assert_response :success, path
      [ path, title ]
    end

    assert_empty titles.values.tally.select { |_, count| count > 1 }, titles.inspect
    assert titles.values.all? { |t| t.end_with?(" · Gaeilge Mhaigh Eo") && t != "Gaeilge Mhaigh Eo" }, titles.inspect
  end

  test "an admin page about one record names it" do
    sign_in_as(users(:admin))

    get edit_lesson_path(@lesson)
    assert_equal "Edit: #{@lesson.display_title} · Gaeilge Mhaigh Eo", title

    # The learner's email stays on the page, out of browser history.
    learner = users(:two)
    get learner_path(learner)
    assert_equal "Learner #{learner.id} · Gaeilge Mhaigh Eo", title

    get lesson_listening_clips_path(@lesson)
    assert_equal "Listening clips: Lesson #{@lesson.number} · Gaeilge Mhaigh Eo", title
  end

  test "an exercise compared without Turbo is a small page with its own title" do
    exercise = exercises(:one)
    exercise.update!(answer: "Tá an ghrian ag scoilteadh na gcloch")
    sign_in_as(@user)

    post exercise_attempt_path(exercise), params: { attempt: "tá an ghrian" }

    assert_response :success
    assert_equal "#{exercise.lesson.display_title} · Exercise 1 · Gaeilge Mhaigh Eo", title
  end
end
