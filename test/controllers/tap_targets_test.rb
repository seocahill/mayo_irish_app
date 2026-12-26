require "test_helper"

# The quiet text links and buttons on learner pages have a tap area at least
# 44 px tall (.tap-link, min-h-11), as Apple and Android advise for phones (#419).
class TapTargetsTest < ActionDispatch::IntegrationTest
  setup do
    @lesson = lessons(:one)
    sign_in_as(users(:two))
  end

  test "Quit on the quiz and the daily review, and their links back to the lesson" do
    get lesson_quiz_path(@lesson)
    assert_select "a.tap-link[href=?]", lesson_path(@lesson)
    assert_select "form[action=?] button.tap-link", reset_lesson_quiz_path(@lesson), text: "Quit"

    get review_path
    assert_select "a.tap-link[href^='/lessons/']"
    assert_select "form[action=?] button.tap-link", reset_review_path, text: "Quit"
  end

  test "Start again in practice and the conversation" do
    get lesson_chat_path(@lesson)
    assert_select "form[action=?] button.tap-link", clear_lesson_chat_path(@lesson), text: "Start again"
    assert_select "a.tap-link[href=?]", lesson_path(@lesson)

    get lesson_conversation_path(@lesson)
    assert_select "form[action=?] button.tap-link", lesson_conversation_path(@lesson), text: "Start again"
    assert_select "a.tap-link[href=?]", lesson_path(@lesson)
  end

  test "back links and How this course works" do
    get root_path
    assert_select "a.tap-link[href=?]", guide_path

    [ whats_new_path, devices_path, weeks_path, words_path, phrases_path ].each do |path|
      get path
      assert_select "a.tap-link[href=?]", root_path, { minimum: 1 }, path
    end

    get native_questions_path(lesson: @lesson.number)
    assert_select "a.tap-link[href=?]", lesson_path(@lesson)
  end

  test "a lesson's links to the other lessons" do
    get lesson_path(@lesson)
    assert_select "a.tap-link[href=?]", lessons_path
  end

  test "Your weeks, Your words, Your phrases and Your listening on Today" do
    lessons(:one).phrases.create!(irish: "Slán abhaile", english: "Safe home")
    QuizQuestion.sync_for(lessons(:one))
    get root_path
    assert_select "a.tap-link[href=?]", weeks_path
    assert_select "a.tap-link[href=?]", words_path
    assert_select "a.tap-link[href=?]", phrases_path
    assert_select "a.tap-link[href=?]", listens_path
  end

  test "the footer's links" do
    get lessons_path
    assert_select "footer" do
      [ guide_path, whats_new_path, devices_path ].each { |path| assert_select "a.tap-link[href=?]", path }
    end
  end
end
