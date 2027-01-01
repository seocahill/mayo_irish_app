require "test_helper"

class CourseToolsControllerTest < ActionDispatch::IntegrationTest
  test "admins see a link to every course tool" do
    sign_in_as(users(:admin))

    get course_tools_path

    assert_response :success
    [ vocabulary_gaps_path, where_taught_path, abairt_usage_path, course_proposals_path, dialect_substitutions_path, usage_path, learners_path, flagged_replies_path, hard_words_path, hard_exercises_path, hard_genders_path, hard_noun_forms_path, hard_clips_path ].each do |path|
      assert_select "#course-tools a[href='#{path}']"
    end
  end

  test "each tool shows how much is waiting there, and nothing when there's none" do
    User.pending_approval.update_all(approved: true)
    CourseProposal.create!(kind: "gap", title: "Weather")
    CourseProposal.create!(kind: "gap", title: "Turf")
    sign_in_as(users(:admin))

    get course_tools_path

    assert_select "[data-waiting=proposals]", text: "2 to decide"
    assert_select "#course-tools a[href='#{course_proposals_path}'] [data-waiting=proposals]"
    assert_select "[data-waiting=flagged_replies]", count: 0
    assert_select "[data-waiting=learners]", count: 0
    assert_select "[data-waiting]", count: 1
    assert_select "#course-tools a[href='#{lesson_recording_suggestions_path(lessons(:one))}']", count: 0
    assert_select "[data-waiting=open_slots]", count: 0
    assert_select "#course-tools", text: /Drafts needing Irish/, count: 0
  end

  test "waiting Abairt recordings and open slots get their own cards" do
    item = vocabulary_items(:dog)
    item.recording_suggestions.create!(abairt_entry_id: 1, irish: item.irish, audio_url: "https://clips.test/1",
                                       speaker_name: "Speaker", check_passed: true)
    draft = Lesson.create!(number: 901, title: "Draft", position: 901, published: false)
    draft.lesson_slots.create!(slot_type: "dialogue", spec: "At the shop")
    sign_in_as(users(:admin))

    get course_tools_path

    assert_select "#course-tools a[href='#{lesson_recording_suggestions_path(lessons(:one))}'] [data-waiting=recordings]", text: "1 word waiting"
    assert_select "#course-tools a[href='#{edit_lesson_path(draft)}'] [data-waiting=open_slots]", text: "1 open slot"
  end

  test "the lessons page links admins to the menu" do
    sign_in_as(users(:admin))

    get lessons_path

    assert_select "a[href='#{course_tools_path}']"
  end

  test "learners see no link and cannot open it" do
    sign_in_as(users(:two))

    get lessons_path
    assert_select "a[href='#{course_tools_path}']", false

    get course_tools_path
    assert_redirected_to root_path
  end

  test "signed-out visitors are sent to sign in" do
    get course_tools_path

    assert_response :redirect
  end
end
