require "test_helper"

# Irish on the lesson page and in search is marked lang="ga", so screen readers
# read it as Irish rather than with English letter rules (#402, WCAG 3.1.2).
class IrishMarkedTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:two)
    @lesson = lessons(:one)
    sign_in_as(@user)
  end

  test "every word in a lesson's word list is marked Irish, and the English is not" do
    @lesson.vocabulary_items.first.update!(genitive: "madra", plural: "madraí")

    get lesson_path(@lesson)

    assert_response :success
    @lesson.vocabulary_items.each do |item|
      assert_select "#vocabulary [lang=ga]", text: item.irish
      assert_select "#vocabulary [lang=ga]", text: item.english, count: 0
    end
    assert_select "#vocabulary [lang=ga]", text: "madraí", count: 2 # the plural column, and inline on phones
  end

  test "Irish in a lesson's text is marked even without a voice to read it" do
    assert_not AbairClient.configured?
    @lesson.lesson_blocks.create!(block_type: "text", position: 99, body: "<p>Say <strong>Dia duit</strong> to a friend.</p>")

    get lesson_path(@lesson)

    assert_select ".lexxy-content strong[lang=ga]", text: "Dia duit"
    assert_select "[data-speakable-target=inline]", count: 0
  end

  test "a word found in search is marked Irish, its English is not" do
    SearchIndex.rebuild!

    get search_path(q: "house")

    assert_response :success
    assert_select "[lang=ga]", text: "teach"
    assert_select "div.font-semibold", text: "teach — house"
    assert_select "mark[lang=ga]", count: 0 # "house" is the English side
  end

  test "an Irish match in search is highlighted as Irish" do
    SearchIndex.rebuild!

    get search_path(q: "teach")

    assert_select "mark[lang=ga]", text: "teach"
  end
end
