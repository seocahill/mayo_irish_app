require "test_helper"

class LessonAlsoInTest < ActionDispatch::IntegrationTest
  setup do
    @one = lessons(:one)
    @one.update!(published: true)
    @two = Lesson.create!(number: 2, title: "Lesson Two", position: 2, published: true)
    @draft = Lesson.create!(number: 3, title: "Draft Three", position: 3, published: false)
    @repeat = @two.vocabulary_items.create!(irish: " Madra", english: "dog", position: 1)
  end

  test "a word another lesson also teaches links to that lesson, both ways" do
    sign_in_as(users(:two))

    get lesson_path(@one)
    assert_select "[data-test=also-in]", count: 1
    assert_select "[data-test=also-in]", text: /Also in\s+Lesson 2/
    assert_select "[data-test=also-in] a[href='#{lesson_path(@two)}'][title='#{@two.display_title}']"

    get lesson_path(@two)
    assert_select "[data-test=also-in] a[href='#{lesson_path(@one)}']"
  end

  test "learners aren't sent to a draft lesson; admins are, but not in learner preview" do
    @draft.vocabulary_items.create!(irish: "teach", english: "house", position: 1)

    sign_in_as(users(:two))
    get lesson_path(@one)
    assert_select "[data-test=also-in] a[href='#{lesson_path(@draft)}']", false

    sign_in_as(users(:admin))
    get lesson_path(@one)
    assert_select "[data-test=also-in] a[href='#{lesson_path(@draft)}']", count: 1

    get lesson_path(@one, preview: 1)
    assert_select "[data-test=also-in] a[href='#{lesson_path(@draft)}']", false
  end

  test "a different spelling, or a capital after the first letter, is another word" do
    @repeat.update!(irish: "mAdra")
    @two.vocabulary_items.create!(irish: "teacha", english: "houses?", position: 2)
    sign_in_as(users(:two))

    get lesson_path(@one)

    assert_select "[data-test=also-in]", false
  end

  test "names three lessons at most, in course order, and counts the rest" do
    [ 6, 5, 4, 7 ].each do |n|
      Lesson.create!(number: n, title: "Lesson #{n}", position: n, published: true)
            .vocabulary_items.create!(irish: "uisce", english: "water", position: 1)
    end
    sign_in_as(users(:two))

    get lesson_path(@one)

    assert_select "[data-test=also-in]", text: /Lesson 4,\s*Lesson 5,\s*Lesson 6\s+and 1 more/
  end
end
