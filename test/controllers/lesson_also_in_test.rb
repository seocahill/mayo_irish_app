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
    assert_select "[data-test=also-in] a[href='#{lesson_path(@two)}']", text: "Lesson 2: Lesson Two"
    assert_select "[data-test=also-in] a .sr-only", text: ": Lesson Two"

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
      Lesson.create!(number: n, title: "Title #{n}", position: n, published: true)
            .vocabulary_items.create!(irish: "uisce", english: "water", position: 1)
    end
    sign_in_as(users(:two))

    get lesson_path(@one)

    assert_select "[data-test=also-in]", count: 2
    assert_select "[data-test=also-in]", text: "Also in Lesson 4: Title 4, Lesson 5: Title 5, Lesson 6: Title 6, and 1 more"
  end

  test "matched as on the Words taught more than once page: a decomposed fada and inner spaces too" do
    @one.vocabulary_items.create!(irish: "an bád", english: "the boat", position: 9)
    @two.vocabulary_items.create!(irish: "an  ba\u0301d\t", english: "the boat", position: 2)
    sign_in_as(users(:two))

    get lesson_path(@one)
    assert_select "[data-test=also-in]", count: 2

    get lesson_path(@two)
    assert_select "[data-test=also-in]", count: 2
  end

  test "signed-out visitors are sent to sign in, so see no links" do
    get lesson_path(@one)

    assert_redirected_to new_session_path
  end
end
