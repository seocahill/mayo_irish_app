require "test_helper"

class PhrasesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @learner = users(:two)
    @lesson = lessons(:one)
  end

  def add_phrases
    @fine = @lesson.phrases.create!(irish: "Tá sé go breá", english: "It is fine", position: 1)
    @home = @lesson.phrases.create!(irish: "Slán abhaile", english: "Safe home", position: 2)
    @hello = @lesson.phrases.create!(irish: "Dia dhuit", english: "hello", position: 3)
    QuizQuestion.sync_for(@lesson)
  end

  test "signed-out visitors are sent to sign in" do
    get phrases_path

    assert_redirected_to new_session_path
  end

  test "lists the learner's own known phrases and phrases on their way" do
    add_phrases
    QuizQuestion.phrase_cards.where(source: @fine).find_each do |q|
      QuizReview.create!(user: @learner, quiz_question: q, box: 3, fsrs_state: QuizReview::REVIEW_STATE, stability: 7.0)
    end
    QuizReview.create!(user: @learner, quiz_question: QuizQuestion.phrase_cards.where(source: @home).first,
                       box: 1, fsrs_state: 1, stability: 1.0)
    QuizQuestion.phrase_cards.where(source: @hello).find_each do |q|
      QuizReview.create!(user: users(:admin), quiz_question: q, box: 3, fsrs_state: QuizReview::REVIEW_STATE, stability: 7.0)
    end
    sign_in_as(@learner)

    get phrases_path

    assert_response :success
    assert_select "title", /Your phrases/
    assert_select "h1", "Your phrases"
    assert_select "h2 a[href=?]", lesson_path(@lesson), text: "Lesson 1: Lesson One"
    assert_select "h2", text: /1 of 3 known/
    assert_select "li", text: /Tá sé go breá\s+It is fine\s+Known/
    assert_select "li", text: /Slán abhaile\s+Safe home\s+On its way/
    assert_select "li span[lang=ga]", 2
    assert_select "li", text: /Dia dhuit/, count: 0
    assert_select "p", text: /1\s+phrase known/
    assert_select "p", text: /1\s+phrase on its way/
  end

  test "says how to start when nothing is in the review yet" do
    add_phrases
    sign_in_as(@learner)

    get phrases_path

    assert_response :success
    assert_select "a[href=?]", lessons_path, text: "Pick a lesson"
    assert_select "ul li", text: /Slán abhaile/, count: 0
  end

  test "Today links to Your phrases once the course has a phrase in the review" do
    sign_in_as(@learner)

    get root_path
    assert_select "a[href=?]", phrases_path, count: 0

    add_phrases
    get root_path
    assert_select "a.tap-link[href=?]", phrases_path, text: "Your phrases"
  end
end
