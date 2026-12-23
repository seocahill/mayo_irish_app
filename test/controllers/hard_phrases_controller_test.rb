require "test_helper"

class HardPhrasesControllerTest < ActionDispatch::IntegrationTest
  test "admins see each hard phrase with its figures, lesson and grammar rule" do
    lesson = lessons(:one)
    rule = grammar_rules(:one)
    phrase = lesson.phrases.create!(irish: "Tá sé fuar", english: "it is cold", source: rule)
    QuizQuestion.sync_for(lesson)
    question = QuizQuestion.find_by!(source: phrase, direction: "ga_en")
    [ false, false, true ].each do |correct|
      ReviewLog.create!(user: users(:two), quiz_question: question, prompt: question.prompt, correct: correct,
                        answered_at: 1.day.ago, box_before: 1, box_after: 1)
    end
    sign_in_as(users(:admin))

    get hard_phrases_path

    assert_response :success
    assert_select "#hard-phrase-#{phrase.id}" do
      assert_select "span[lang=ga]", text: "Tá sé fuar"
      assert_select "dd", text: "2 of 3 (67%)"
      assert_select "a[href='#{lesson_path(lesson)}']"
      assert_select "[data-test=grammar-rule] a[href='#{lesson_path(lesson, anchor: "grammar-rule-#{rule.id}")}']", text: rule.title
      assert_select "a[href='#{edit_lesson_path(lesson)}']"
    end
  end

  test "a phrase from no grammar rule shows no rule" do
    lesson = lessons(:one)
    phrase = lesson.phrases.create!(irish: "Slán leat", english: "goodbye")
    QuizQuestion.sync_for(lesson)
    question = QuizQuestion.find_by!(source: phrase, direction: "ga_en")
    3.times do
      ReviewLog.create!(user: users(:two), quiz_question: question, prompt: question.prompt, correct: false,
                        answered_at: 1.day.ago, box_before: 1, box_after: 1)
    end
    sign_in_as(users(:admin))

    get hard_phrases_path

    assert_select "#hard-phrase-#{phrase.id} [data-test=grammar-rule]", false
  end

  test "with nothing to show it says so" do
    sign_in_as(users(:admin))

    get hard_phrases_path

    assert_select "#hard-phrases-none"
    assert_select "#hard-phrases", false
  end

  test "course tools links to it" do
    sign_in_as(users(:admin))

    get course_tools_path

    assert_select "#course-tools a[href='#{hard_phrases_path}']", text: /Phrases learners miss/
  end

  test "learners cannot open it" do
    sign_in_as(users(:two))

    get hard_phrases_path

    assert_redirected_to root_path
  end

  test "signed-out visitors are sent to sign in" do
    get hard_phrases_path

    assert_redirected_to new_session_path
  end

  test "editors see it without the edit link" do
    lesson = lessons(:one)
    phrase = lesson.phrases.create!(irish: "Tá sé fuar", english: "it is cold")
    QuizQuestion.sync_for(lesson)
    question = QuizQuestion.find_by!(source: phrase, direction: "ga_en")
    [ false, false, true ].each do |correct|
      ReviewLog.create!(user: users(:two), quiz_question: question, prompt: question.prompt, correct: correct,
                        answered_at: 1.day.ago, box_before: 1, box_after: 1)
    end
    users(:two).update!(editor: true)
    sign_in_as(users(:two))

    get hard_phrases_path

    assert_select "#hard-phrase-#{phrase.id}" do
      assert_select "a[href='#{lesson_path(lesson)}']"
      assert_select "a[href='#{edit_lesson_path(lesson)}']", count: 0
    end
  end
end
