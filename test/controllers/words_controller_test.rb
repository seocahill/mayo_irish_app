require "test_helper"

class WordsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @learner = users(:two)
    @lesson = lessons(:one)
    QuizQuestion.sync_for(@lesson)
  end

  test "signed-out visitors are sent to sign in" do
    get words_path

    assert_redirected_to new_session_path
  end

  test "lists the learner's own known words and words on their way" do
    QuizQuestion.meaning_cards.where(source: vocabulary_items(:dog)).find_each do |q|
      QuizReview.create!(user: @learner, quiz_question: q, box: 3, fsrs_state: QuizReview::REVIEW_STATE, stability: 7.0)
    end
    QuizReview.create!(user: @learner, quiz_question: QuizQuestion.meaning_cards.find_by!(source: vocabulary_items(:house)),
                       box: 1, fsrs_state: 1, stability: 1.0)
    QuizQuestion.meaning_cards.where(source: vocabulary_items(:water)).find_each do |q|
      QuizReview.create!(user: users(:admin), quiz_question: q, box: 3, fsrs_state: QuizReview::REVIEW_STATE, stability: 7.0)
    end
    sign_in_as(@learner)

    get words_path

    assert_response :success
    assert_select "title", /Your words/
    assert_select "h1", "Your words"
    assert_select "h2 a[href=?]", lesson_path(@lesson), text: "Lesson 1: Lesson One"
    assert_select "h2", text: /1 of 4 known/
    assert_select "li", text: /madra\s+dog\s+Known/
    assert_select "li", text: /teach\s+house\s+On its way/
    assert_select "li span[lang=ga]", 2
    assert_select "li", text: /uisce/, count: 0
    assert_select "p", text: /1\s+word known/
    assert_select "p", text: /1\s+word on its way/
  end

  test "says how to start when nothing is in the review yet" do
    sign_in_as(@learner)

    get words_path

    assert_response :success
    assert_select "a[href=?]", lessons_path, text: "Pick a lesson"
    assert_select "ul li", text: /madra/, count: 0
  end

  test "Today links to Your words" do
    sign_in_as(@learner)

    get root_path

    assert_select "a[href=?]", words_path, text: "Your words"
  end
end
