require "test_helper"

class UsageControllerTest < ActionDispatch::IntegrationTest
  test "admins see the weekly figures" do
    sign_in_as(users(:admin))

    get usage_path

    assert_response :success
    assert_select "#weeks-heading"
    assert_select "#weeks-heading + ul > li", UsageReport::WEEKS
    assert_select "#stop-heading"
  end

  test "each week shows the habit figures and listening" do
    travel_to Time.zone.parse("2026-10-30 12:00") do
      QuizQuestion.sync_for(lessons(:one))
      [ 0, 1 ].each do |i|
        ReviewLog.create!(user: users(:two), quiz_question: QuizQuestion.first, answered_at: i.days.ago, correct: true,
                          box_before: 1, box_after: 2, prompt: "x")
      end
      ListeningDay.add(users(:two), 180)
      User.update_all(created_at: 1.year.ago)
      users(:two).update_column(:created_at, 1.day.ago)
      sign_in_as(users(:admin))

      get usage_path

      assert_select "#weeks-heading + ul > li:first-child" do # newest week first
        assert_select "dt", text: "Days practised (median)"
        assert_select "dd", text: "2 days"
        assert_select "dt", text: "Listened"
        assert_select "dd", text: "3 min"
        assert_select "dt", text: "New learners back within 7 days of joining"
        assert_select "dd", text: "1 of 1"
      end
    end
  end

  test "learners cannot see it" do
    sign_in_as(users(:two))

    get usage_path

    assert_redirected_to root_path
  end

  test "signed-out visitors are sent to sign in" do
    get usage_path

    assert_redirected_to new_session_path
  end
end
