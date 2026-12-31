require "test_helper"

class GrammarControllerTest < ActionDispatch::IntegrationTest
  setup do
    @learner = users(:two)
    @lesson = lessons(:one)
  end

  test "signed-out visitors are sent to sign in" do
    get grammar_path

    assert_redirected_to new_session_path
  end

  test "before any grammar is used it says how to get there" do
    sign_in_as(@learner)

    get grammar_path

    assert_response :success
    assert_select "title", /Your grammar/
    assert_select "h1", "Your grammar"
    assert_select "div", text: /hasn't seen you use a lesson's grammar yet/
    assert_select "a[href=?]", lessons_path, text: "Pick a lesson"
  end

  test "lists the lessons whose grammar the tutor saw the learner use, with their rules and the day" do
    rule = @lesson.grammar_rules.create!(number: 1, title: "The verb to be", position: 1)
    SectionProgress.create!(user: @learner, lesson: @lesson, section_type: "grammar", completed_at: Time.zone.parse("2026-12-03 18:00"))
    two = Lesson.create!(number: 2, title: "Lesson Two", position: 2)
    SectionProgress.create!(user: @learner, lesson: two, section_type: "grammar") # not marked used yet
    SectionProgress.create!(user: @learner, lesson: two, section_type: "vocabulary", completed_at: 1.day.ago)
    SectionProgress.create!(user: users(:admin), lesson: two, section_type: "grammar", completed_at: 1.day.ago)
    sign_in_as(@learner)

    get grammar_path

    assert_select "p", text: /1\s+lesson's grammar used in conversation/
    assert_select "ul[aria-label=?] > li", "Lessons whose grammar you used", 1 do
      assert_select "a[href=?]", lesson_path(@lesson), text: @lesson.display_title
      assert_select "a[href=?]", lesson_path(@lesson, anchor: "grammar-rule-#{rule.id}"), text: "The verb to be"
      assert_select "span", text: "Used on 3 December 2026"
    end
  end

  test "a lesson the learner can no longer open is counted but not named" do
    SectionProgress.create!(user: @learner, lesson: @lesson, section_type: "grammar", completed_at: 1.day.ago)
    @lesson.update!(published: false)
    sign_in_as(@learner)

    get grammar_path

    assert_select "p", text: /1\s+lesson's grammar used in conversation/
    assert_select "a[href=?]", lesson_path(@lesson), count: 0
    assert_select "ul[aria-label]", count: 0
    assert_select "p", text: "1 more is counted from a lesson that isn't in the course just now."
  end

  test "the grammar line under What you can do links here" do
    SectionProgress.create!(user: @learner, lesson: @lesson, section_type: "grammar", completed_at: 1.day.ago)
    sign_in_as(@learner)

    get root_path

    assert_select "section[aria-labelledby=can-do-heading] li", text: /The tutor saw you use the grammar of 1 lesson/ do
      assert_select "a[href=?]", grammar_path, text: /See each one on Your grammar/
    end
  end

  test "Today links to Your grammar" do
    sign_in_as(@learner)

    get root_path

    assert_select "a[href=?]", grammar_path, text: "Your grammar"
  end

  test "the day it was marked is the Irish day, in summer time too" do
    SectionProgress.create!(user: @learner, lesson: @lesson, section_type: "grammar",
                            completed_at: Time.utc(2026, 7, 1, 23, 30)) # 00:30 on 2 July in Irish summer time
    sign_in_as(@learner)

    get grammar_path

    assert_select "span", text: "Used on 2 July 2026"
  end
end
