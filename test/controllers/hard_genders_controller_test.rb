require "test_helper"

class HardGendersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @item = vocabulary_items(:dog)
    @item.update!(part_of_speech: "noun", gender: "f")
    @question = QuizQuestion.find_by!(source: @item, direction: "gender")
  end

  def log(user, correct, at: 1.day.ago)
    ReviewLog.create!(user: user, quiz_question: @question, prompt: @question.prompt, correct: correct,
                      answered_at: at, box_before: 1, box_after: 1)
  end

  test "admins see each hard noun with its word-list gender, figures and links" do
    [ false, false, true ].each { |correct| log(users(:two), correct) }
    sign_in_as(users(:admin))

    get hard_genders_path

    assert_response :success
    assert_select "#hard-gender-#{@item.id}" do
      assert_select "span[lang=ga]", text: "madra"
      assert_select "span", text: "Feminine"
      assert_select "dd", text: "2 of 3 (67%)"
      assert_select "dd", text: "1"
      assert_select "a[href='#{lesson_path(@item.lesson)}']"
      assert_select "a[href='#{edit_lesson_path(@item.lesson)}']"
    end
  end

  test "admins' answers, old answers and too few answers are left out" do
    3.times { log(users(:admin), false) }
    3.times { log(users(:two), false, at: (HardGenders::DAYS + 1).days.ago) }
    2.times { log(users(:two), false) }
    sign_in_as(users(:admin))

    get hard_genders_path

    assert_select "#hard-genders-none"
    assert_select "#hard-genders", false
  end

  test "a word no longer marked as a noun still shows, marked as out of the review" do
    3.times { log(users(:two), false) }
    @item.update!(part_of_speech: "other")
    sign_in_as(users(:admin))

    get hard_genders_path

    assert_select "#hard-gender-#{@item.id}", text: /No longer marked as a noun/
  end

  test "a noun with no gender in the word list says so" do
    3.times { log(users(:two), false) }
    @item.update!(gender: nil)
    sign_in_as(users(:admin))

    get hard_genders_path

    assert_select "#hard-gender-#{@item.id}", text: /No gender in the word list/
  end

  test "it is listed in the course tools" do
    sign_in_as(users(:admin))
    get course_tools_path
    assert_select "#course-tools a[href='#{hard_genders_path}']"
  end

  test "signed-out visitors are sent to sign in" do
    get hard_genders_path

    assert_redirected_to new_session_path
  end

  test "learners cannot open it" do
    sign_in_as(users(:two))

    get hard_genders_path

    assert_redirected_to root_path
  end

  test "editors see it without the edit link" do
    [ false, false, true ].each { |correct| log(users(:two), correct) }
    users(:two).update!(editor: true)
    sign_in_as(users(:two))

    get hard_genders_path

    assert_select "#hard-gender-#{@item.id}" do
      assert_select "a[href='#{lesson_path(@item.lesson)}']"
      assert_select "a[href='#{edit_lesson_path(@item.lesson)}']", count: 0
    end
  end
end
