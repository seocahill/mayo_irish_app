require "test_helper"

# The Next and Previous links at the foot of a lesson only offer lessons the
# reader can see, in the same part of the course.
class LessonNavigationTest < ActionDispatch::IntegrationTest
  setup do
    @one = lessons(:one)
    @draft = Lesson.create!(number: 2, title: "Draft", position: 2, published: false)
    @three = Lesson.create!(number: 3, title: "Three", position: 3)
    @theme = Lesson.create!(number: 801, title: "Weather words", position: 4, lesson_type: "thematic_vocab")
    @theme_two = Lesson.create!(number: 802, title: "Farm words", position: 5, lesson_type: "thematic_vocab")
  end

  test "a learner's Next skips a draft lesson" do
    sign_in_as(users(:two))

    get lesson_path(@one)

    assert_select "a[href=?]", lesson_path(@three), text: /Lesson 3/
    assert_select "a[href=?]", lesson_path(@draft), 0
  end

  test "a learner's Previous skips a draft lesson" do
    sign_in_as(users(:two))

    get lesson_path(@three)

    assert_select "a[href=?]", lesson_path(@one), text: /Lesson 1/
    assert_select "a[href=?]", lesson_path(@draft), 0
  end

  test "an admin's Next includes drafts, but not when previewing as a learner" do
    sign_in_as(users(:admin))

    get lesson_path(@one)
    assert_select "a[href=?]", lesson_path(@draft), text: /Lesson 2/

    get lesson_path(@one, preview: 1)
    assert_select "a[href=?]", lesson_path(@draft), 0
    assert_select "a[href=?]", lesson_path(@three, preview: 1), text: /Lesson 3/
  end

  test "the last curriculum lesson has no Next into the word lists" do
    sign_in_as(users(:two))

    get lesson_path(@three)

    assert_select "a[href=?]", lesson_path(@theme), 0
  end

  test "word lists link to each other, not back into the curriculum" do
    sign_in_as(users(:two))

    get lesson_path(@theme)

    assert_select "a[href=?]", lesson_path(@theme_two), text: /Lesson 802/
    assert_select "a[href=?]", lesson_path(@three), 0
  end

  test "neighbours on the model follow the reader" do
    assert_equal @three, @one.next_lesson(users(:two))
    assert_equal @draft, @one.next_lesson(users(:admin))
    assert_equal @one, @three.previous_lesson(nil)
    assert_nil @three.next_lesson(users(:two))
  end

  test "the first word list has no Previous back into the curriculum" do
    sign_in_as(users(:two))

    get lesson_path(@theme)

    assert_select "a[href=?]", lesson_path(@three), 0
  end

  test "DIAS material only links to DIAS material" do
    dias = Lesson.create!(number: 901, title: "Foxford notes", position: 6, lesson_type: "dias_material")
    dias_two = Lesson.create!(number: 902, title: "Erris notes", position: 7, lesson_type: "dias_material")
    sign_in_as(users(:two))

    get lesson_path(dias)

    assert_select "a[href=?]", lesson_path(dias_two), text: /Lesson 902/
    assert_select "a[href=?]", lesson_path(@theme_two), 0
  end

  test "lessons sharing a position are still reachable, in id order" do
    tied = Lesson.create!(number: 4, title: "Tied", position: @three.position)

    assert_equal tied, @three.next_lesson(users(:two))
    assert_equal @three, tied.previous_lesson(users(:two))
    assert_equal @one, @three.previous_lesson(users(:two))
    assert_nil tied.next_lesson(users(:two))
    assert_equal [ @three, tied ], Lesson.curriculum.ordered.where(position: @three.position).to_a
  end
end
