require "test_helper"

class DialectSubstitutionsControllerTest < ActionDispatch::IntegrationTest
  test "admins can add, edit and remove a pair" do
    sign_in_as(users(:admin))

    assert_difference -> { DialectSubstitution.count }, 1 do
      post dialect_substitutions_path, params: { dialect_substitution: { other_form: "deacair", mayo_form: "doiligh" } }
    end
    pair = DialectSubstitution.last
    get dialect_substitutions_path
    assert_select "strong[lang=ga]", "doiligh"

    patch dialect_substitution_path(pair), params: { dialect_substitution: { note: "Mayo" } }
    assert_equal "Mayo", pair.reload.note

    assert_difference -> { DialectSubstitution.count }, -1 do
      delete dialect_substitution_path(pair)
    end
  end

  test "the list shows which lessons still use the other form" do
    sign_in_as(users(:admin))
    lessons(:one).vocabulary_items.create!(irish: "deacair", english: "difficult", gender: "m")
    DialectSubstitution.create!(other_form: "deacair", mayo_form: "doiligh")
    DialectSubstitution.create!(other_form: "nonesuch", mayo_form: "x")

    get dialect_substitutions_path

    assert_response :success
    assert_select "a[href=?]", edit_lesson_path(lessons(:one))
    assert_match I18n.t("dialect_substitutions.index.not_found"), response.body
  end

  test "a pair needs both forms" do
    sign_in_as(users(:admin))

    post dialect_substitutions_path, params: { dialect_substitution: { other_form: "deacair" } }

    assert_response :unprocessable_entity
  end

  test "the lesson editor points out where the other form appears" do
    lesson = lessons(:one)
    lesson.vocabulary_items.create!(irish: "deacair", english: "difficult", gender: "m")
    DialectSubstitution.create!(other_form: "deacair", mayo_form: "doiligh")
    sign_in_as(users(:admin))

    get edit_lesson_path(lesson)

    assert_select "#dialect-hits-heading"
  end

  test "a hit in the vocabulary notes links to the notes on the lesson editor" do
    lesson = lessons(:one)
    lesson.update!(vocabulary_notes_content: "<p>deacair</p>")
    DialectSubstitution.create!(other_form: "deacair", mayo_form: "doiligh")
    sign_in_as(users(:admin))

    get edit_lesson_path(lesson)

    assert_select "a[href=?]", edit_lesson_path(lesson, anchor: "vocabulary-notes")
    assert_select "form#vocabulary-notes"
  end

  test "each linked hit on the lesson editor lands on an element with that id" do
    lesson = lessons(:one)
    item = lesson.vocabulary_items.create!(irish: "deacair", english: "difficult", gender: "m")
    exercise = lesson.exercises.create!(number: 3, prompt: "Tá sé deacair", answer: nil)
    lesson.update!(intro_video_transcript: "deacair")
    DialectSubstitution.create!(other_form: "deacair", mayo_form: "doiligh")
    sign_in_as(users(:admin))

    get edit_lesson_path(lesson)

    %W[vocabulary_item_#{item.id} exercise_#{exercise.id} lesson_intro_video_transcript].each do |anchor|
      assert_select "#dialect-hits-heading ~ ul a[href=?]", edit_lesson_path(lesson, anchor: anchor)
      assert_select "##{anchor}"
    end
  end

  test "learners and visitors are kept out" do
    get dialect_substitutions_path
    assert_redirected_to new_session_path

    assert_no_difference -> { DialectSubstitution.count } do
      post dialect_substitutions_path, params: { dialect_substitution: { other_form: "a", mayo_form: "b" } }
    end
    assert_redirected_to new_session_path

    sign_in_as(users(:two))
    get dialect_substitutions_path
    assert_redirected_to root_path
    pair = DialectSubstitution.create!(other_form: "a", mayo_form: "b")
    assert_no_difference -> { DialectSubstitution.count } do
      delete dialect_substitution_path(pair)
    end
    assert_redirected_to root_path
  end
end
