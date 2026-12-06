require "test_helper"

# The course page marks the lesson Today's path is working on ("You're here")
# and links straight to it from the top of the page.
class LessonsCurrentLessonTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:two)
    @one = lessons(:one)
    @two = Lesson.create!(number: 2, title: "Lesson Two", position: 2)
    @two.vocabulary_items.create!(irish: "bád", english: "boat", position: 1)
    QuizQuestion.sync_for(@one)
    QuizQuestion.sync_for(@two)
  end

  def know_all(lesson)
    lesson.quiz_questions.meaning_cards.find_each do |q|
      QuizReview.create!(user: @user, quiz_question: q, box: 3, fsrs_state: 2, stability: 7.0)
    end
  end

  test "a new learner is placed on the first lesson with words" do
    sign_in_as(@user)

    get lessons_path

    assert_response :success
    assert_select "#lesson_#{@one.id} a[aria-current=step]" do
      assert_select "[data-test=you-are-here]", text: "You're here"
    end
    assert_select "[data-test=you-are-here]", 1
    assert_select "a[data-test=jump-to-current][href=?]", "#lesson_#{@one.id}", text: /lesson 1: Lesson One/
  end

  test "once every word in a lesson is known the next lesson is marked" do
    know_all(@one)
    sign_in_as(@user)

    get lessons_path

    assert_select "#lesson_#{@two.id} a[aria-current=step] [data-test=you-are-here]"
    assert_select "#lesson_#{@one.id} [aria-current]", 0
    assert_select "a[data-test=jump-to-current][href=?]", "#lesson_#{@two.id}"
  end

  test "the page marks the same lesson Today's path works on" do
    know_all(@one)
    sign_in_as(@user)

    get lessons_path

    expected = DailyPath.new(@user).current_lesson
    assert_equal @two, expected
    assert_select "a[data-test=jump-to-current][href=?]", "#lesson_#{expected.id}"
  end

  test "a learner is never placed on a draft lesson" do
    know_all(@one)
    @two.update!(published: false)
    three = Lesson.create!(number: 3, title: "Lesson Three", position: 3)
    three.vocabulary_items.create!(irish: "cat", english: "cat", position: 1)
    QuizQuestion.sync_for(three)
    sign_in_as(@user)

    get lessons_path

    assert_select "#lesson_#{@two.id}", 0
    assert_select "#lesson_#{three.id} a[aria-current=step] [data-test=you-are-here]"
  end

  test "an admin sees the marker beside the edit links" do
    sign_in_as(users(:admin))

    get lessons_path

    assert_response :success
    assert_select "#lesson_#{@one.id} [data-test=you-are-here]"
    assert_select "#lesson_#{@one.id} a[href=?]", edit_lesson_path(@one)
  end

  test "nothing is marked once every lesson is known" do
    know_all(@one)
    know_all(@two)
    sign_in_as(@user)

    get lessons_path

    assert_response :success
    assert_select "[data-test=you-are-here]", 0
    assert_select "[data-test=jump-to-current]", 0
  end

  test "each lesson still shows its word count" do
    sign_in_as(@user)

    get lessons_path

    assert_select "#lesson_#{@one.id}", text: /4 words/
    assert_select "#lesson_#{@two.id}", text: /1 word/
  end

  test "word counts come from one grouped query, not one per lesson" do
    3.times { |i| Lesson.create!(number: 10 + i, title: "Extra #{i}", position: 10 + i) }
    sign_in_as(@user)
    queries = []
    callback = ->(*, payload) { queries << payload[:sql] if payload[:sql].include?("vocabulary_items") }

    ActiveSupport::Notifications.subscribed(callback, "sql.active_record") { get lessons_path }

    assert_response :success
    per_lesson = queries.count { |sql| sql.match?(/COUNT\(\*\) FROM "vocabulary_items" WHERE "vocabulary_items"."lesson_id" = /) }
    assert_equal 0, per_lesson
  end
end
