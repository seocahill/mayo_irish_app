require "test_helper"

class RepeatedWordsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @two = Lesson.create!(number: 2, title: "Lesson Two", position: 2, published: false)
    vocabulary_items(:dog).update!(part_of_speech: "noun", plural: "madraí")
    @repeat = @two.vocabulary_items.create!(irish: "madra", english: "dog", position: 1,
                                            part_of_speech: "noun", gender: "f", plural: "madraí")
  end

  test "admins see each repeated word with every place it appears" do
    sign_in_as(users(:admin))

    get repeated_words_path

    assert_response :success
    assert_select "#repeated-words-totals", text: "1 word appears more than once; 1 repeat a meaning."
    assert_select "#repeated-word-0" do
      assert_select "h2[lang=ga]", text: "madra"
      assert_select ".chip", text: "Same meaning more than once"
      assert_select ".chip", text: "Word lists disagree on: gender"
      assert_select "#repeated-word-item-#{vocabulary_items(:dog).id}", text: /masculine/
      assert_select "#repeated-word-item-#{@repeat.id}" do
        assert_select "a[href='#{lesson_path(@two)}']"
        assert_select "a[href='#{edit_lesson_path(@two)}']"
        assert_select ".chip", text: "Draft"
        assert_select "p", text: /feminine/
      end
    end
  end

  test "a noun with empty details says none, and a word with no part of speech shows only its meaning" do
    @repeat.update!(gender: nil, plural: "")
    unclassified = lessons(:one).vocabulary_items.create!(irish: "uisce", english: "water", position: 9)
    sign_in_as(users(:admin))

    get repeated_words_path

    assert_select "#repeated-word-item-#{@repeat.id} p", text: /gender: none · plural: none · genitive: none/
    assert_select "#repeated-word-item-#{unclassified.id}" do
      assert_select "p", text: "water"
      assert_select "p", text: /gender/, count: 0
    end
  end

  test "says so when no word repeats" do
    @repeat.destroy!
    sign_in_as(users(:admin))

    get repeated_words_path

    assert_select "#repeated-words-none"
    assert_select "#repeated-words", false
  end

  test "it is listed in the course tools" do
    sign_in_as(users(:admin))
    get course_tools_path
    assert_select "#course-tools a[href='#{repeated_words_path}']"
  end

  test "signed-out visitors are sent to sign in" do
    get repeated_words_path

    assert_redirected_to new_session_path
  end

  test "learners cannot open it" do
    sign_in_as(users(:two))

    get repeated_words_path

    assert_redirected_to root_path
  end

  test "editors see it without the edit links" do
    users(:two).update!(editor: true)
    sign_in_as(users(:two))

    get repeated_words_path

    assert_select "#repeated-word-item-#{@repeat.id}" do
      assert_select "a[href='#{lesson_path(@two)}']"
      assert_select "a[href='#{edit_lesson_path(@two)}']", count: 0
    end
  end
end
