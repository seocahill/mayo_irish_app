require "test_helper"

class HardNounFormsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @item = vocabulary_items(:dog)
    @item.update!(plural: "madraí")
    QuizQuestion.sync_for(@item.lesson)
    @question = QuizQuestion.find_by!(source: @item, direction: "plural")
  end

  def log(user, correct, at: 1.day.ago)
    ReviewLog.create!(user: user, quiz_question: @question, prompt: @question.prompt, correct: correct,
                      answered_at: at, box_before: 1, box_after: 1)
  end

  test "admins see each hard form with the word list's form, figures and links" do
    [ false, false, true ].each { |correct| log(users(:two), correct) }
    sign_in_as(users(:admin))

    get hard_noun_forms_path

    assert_response :success
    assert_select "#hard-noun-form-#{@item.id}-plural" do
      assert_select "span[lang=ga]", text: "madra"
      assert_select "span", text: "Plural in the word list:"
      assert_select "span[lang=ga]", text: "madraí"
      assert_select "dd", text: "2 of 3 (67%)"
      assert_select "dd", text: "1"
      assert_select "a[href='#{lesson_path(@item.lesson)}']"
      assert_select "a[href='#{edit_lesson_path(@item.lesson)}']"
    end
  end

  test "admins' answers, old answers and too few answers are left out" do
    3.times { log(users(:admin), false) }
    3.times { log(users(:two), false, at: (HardNounForms::DAYS + 1).days.ago) }
    2.times { log(users(:two), false) }
    sign_in_as(users(:admin))

    get hard_noun_forms_path

    assert_select "#hard-noun-forms-none"
    assert_select "#hard-noun-forms", false
  end

  test "an edited form keeps its answers and shows the new form; a removed one drops out" do
    3.times { log(users(:two), false) }
    @item.update!(plural: "[edited plural]")
    sign_in_as(users(:admin))

    get hard_noun_forms_path
    assert_select "#hard-noun-form-#{@item.id}-plural span[lang=ga]", text: "[edited plural]"
    assert_select "#hard-noun-form-#{@item.id}-plural dd", text: "3 of 3 (100%)"

    @item.update!(plural: nil)
    get hard_noun_forms_path
    assert_select "#hard-noun-forms-none"
  end

  test "it is listed in the course tools" do
    sign_in_as(users(:admin))
    get course_tools_path
    assert_select "#course-tools a[href='#{hard_noun_forms_path}']"
  end

  test "signed-out visitors are sent to sign in" do
    get hard_noun_forms_path

    assert_redirected_to new_session_path
  end

  test "learners cannot open it" do
    sign_in_as(users(:two))

    get hard_noun_forms_path

    assert_redirected_to root_path
  end

  test "editors see it without the edit link" do
    [ false, false, true ].each { |correct| log(users(:two), correct) }
    users(:two).update!(editor: true)
    sign_in_as(users(:two))

    get hard_noun_forms_path

    assert_select "#hard-noun-form-#{@item.id}-plural" do
      assert_select "a[href='#{lesson_path(@item.lesson)}']"
      assert_select "a[href='#{edit_lesson_path(@item.lesson)}']", count: 0
    end
  end
end
