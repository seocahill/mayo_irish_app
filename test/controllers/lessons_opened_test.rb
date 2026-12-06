require "test_helper"

# On the course page, a lesson with no words to learn (an introduction, the
# alphabet) doesn't say "0 words", and shows "Opened" once the learner has
# opened it, as Today's path counts it.
class LessonsOpenedTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:two)
    @intro = Lesson.create!(number: 0, title: "Introduction", position: 0)
  end

  test "a lesson with no words doesn't say 0 words" do
    sign_in_as(@user)

    get lessons_path

    assert_select "#lesson_#{@intro.id}", text: /0 words/, count: 0
    assert_select "#lesson_#{lessons(:one).id}", text: /4 words/
  end

  test "an opened lesson with no words shows Opened" do
    LessonVisit.record(user: @user, lesson: @intro)
    sign_in_as(@user)

    get lessons_path

    assert_select "#lesson_#{@intro.id} [data-test=opened]", text: /Opened/
  end

  test "an unopened lesson with no words shows nothing" do
    sign_in_as(@user)

    get lessons_path

    assert_select "#lesson_#{@intro.id} [data-test=opened]", 0
  end

  test "a lesson with words isn't marked Opened just for being opened" do
    LessonVisit.record(user: @user, lesson: lessons(:one))
    sign_in_as(@user)

    get lessons_path

    assert_select "#lesson_#{lessons(:one).id} [data-test=opened]", 0
  end

  test "another learner's visit doesn't count" do
    LessonVisit.record(user: users(:one), lesson: @intro)
    sign_in_as(@user)

    get lessons_path

    assert_select "#lesson_#{@intro.id} [data-test=opened]", 0
  end

  test "grammar still shows for a lesson with no words" do
    @intro.update!(grammar: "Some notes")
    sign_in_as(@user)

    get lessons_path

    assert_select "#lesson_#{@intro.id}", text: /Grammar/
  end

  test "an unopened lesson with no words and no grammar has no details line" do
    sign_in_as(@user)

    get lessons_path

    assert_select "#lesson_#{@intro.id} span.font-mono.uppercase", 0
  end

  test "admins still see 0 words, as a prompt on drafts" do
    draft = Lesson.create!(number: 50, title: "New draft", position: 50, published: false)
    LessonVisit.record(user: users(:admin), lesson: draft)
    sign_in_as(users(:admin))

    get lessons_path

    assert_select "#lesson_#{draft.id}", text: /0 words/
    assert_select "#lesson_#{draft.id} [data-test=opened]", 0
  end

  test "only curriculum lessons show Opened, as on Today" do
    theme = Lesson.create!(number: 801, title: "Empty theme", position: 801, lesson_type: "thematic_vocab")
    LessonVisit.record(user: @user, lesson: theme)
    sign_in_as(@user)

    get lessons_path

    assert_select "#lesson_#{theme.id} [data-test=opened]", 0
  end

  test "a complete lesson's tick is named for screen readers" do
    QuizQuestion.sync_for(lessons(:one))
    lessons(:one).quiz_questions.meaning_cards.find_each do |q|
      QuizReview.create!(user: @user, quiz_question: q, box: 3, fsrs_state: 2, stability: 7.0)
    end
    sign_in_as(@user)

    get lessons_path

    assert_select "#lesson_#{lessons(:one).id} .sr-only", text: "Complete"
  end
end
