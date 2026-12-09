require "test_helper"

class DailyTimesControllerTest < ActionDispatch::IntegrationTest
  test "an unknown time clears the choice rather than saving it" do
    users(:two).update!(daily_minutes: 10)
    sign_in_as(users(:two))
    [ "7", "0", "-5", "abc", "" ].each do |value|
      patch daily_time_path, params: { minutes: value }

      assert_nil users(:two).reload.daily_minutes
    end
  end

  test "choosing a time needs a signed-in learner" do
    patch daily_time_path, params: { minutes: 5 }

    assert_redirected_to new_session_path
  end

  test "a malformed time is cleared, not an error" do
    users(:two).update!(daily_minutes: 10)
    sign_in_as(users(:two))
    patch daily_time_path, params: { minutes: [ "5" ] }

    assert_redirected_to root_path
    assert_nil users(:two).reload.daily_minutes
  end
end
