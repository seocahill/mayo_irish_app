require "test_helper"

class DevicesControllerTest < ActionDispatch::IntegrationTest
  IPHONE = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1".freeze
  WINDOWS_CHROME = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36".freeze

  setup do
    @learner = users(:two)
    @phone = @learner.sessions.create!(user_agent: IPHONE, ip_address: "203.0.113.7", created_at: 3.days.ago)
    @laptop = @learner.sessions.create!(user_agent: WINDOWS_CHROME, created_at: 10.days.ago)
    @someone_elses = users(:one).sessions.create!(user_agent: IPHONE)
  end

  test "lists every place the learner is signed in, marking this device" do
    sign_in_as(@learner)
    get devices_path

    assert_response :success
    assert_select "h1", "Your devices"
    assert_select "ul[aria-labelledby=devices-heading] > li", count: 3
    assert_select "ul[aria-labelledby=devices-heading] > li:first-child", text: /A browser\s+This device/
    assert_select "li", text: /Safari on iPhone/
    assert_select "li", text: /Chrome on Windows/
    assert_select "form[action=?] button", session_path, text: "Sign out here"
    assert_select "form[action=?][data-turbo-confirm]", others_devices_path
    assert_no_match "203.0.113.7", response.body
    assert_select "form[action=?]", device_path(@phone)
    assert_select "form[action=?]", device_path(@someone_elses), count: 0
    assert_select "form[action=?]", session_path
    assert_select "form[action=?] button", others_devices_path, text: "Sign out of all other devices"
  end

  test "the footer links to Your devices" do
    sign_in_as(@learner)
    get root_path

    assert_select "footer a[href=?]", devices_path, text: "Your devices"
  end

  test "signing out of another device ends that sign-in only" do
    sign_in_as(@learner)

    assert_difference -> { Session.count }, -1 do
      delete device_path(@phone)
    end

    assert_redirected_to devices_path
    assert_response :see_other
    assert_not Session.exists?(@phone.id)
    assert Session.exists?(@laptop.id)
    follow_redirect!
    assert_response :success
    assert_select "div", text: "Signed out of that device."
  end

  test "the device in use isn't ended here; that's Sign out" do
    sign_in_as(@learner)
    current = Current.session

    assert_no_difference -> { Session.count } do
      delete device_path(current)
    end

    assert_response :not_found
  end

  test "another learner's sign-in can't be ended" do
    sign_in_as(@learner)

    assert_no_difference -> { Session.count } do
      delete device_path(@someone_elses)
    end

    assert_response :not_found
  end

  test "signing out of all other devices keeps this one and other learners' sign-ins" do
    sign_in_as(@learner)
    current = Current.session

    delete others_devices_path

    assert_redirected_to devices_path
    assert_equal [ current.id ], @learner.sessions.reload.pluck(:id)
    assert Session.exists?(@someone_elses.id)
    follow_redirect!
    assert_select "div", text: "Signed out of 2 other devices."
    assert_select "form[action=?]", others_devices_path, count: 0
  end

  test "an ended sign-in can't be used again" do
    phone_cookie = nil
    sign_in_as(@learner)
    delete device_path(@phone)

    ActionDispatch::TestRequest.create.cookie_jar.tap do |jar|
      jar.signed[:session_id] = @phone.id
      phone_cookie = jar[:session_id]
    end
    cookies["session_id"] = phone_cookie
    get devices_path

    assert_redirected_to new_session_path
  end

  test "needs a signed-in learner" do
    get devices_path
    assert_redirected_to new_session_path

    assert_no_difference -> { Session.count } do
      delete others_devices_path
    end
    assert_redirected_to new_session_path
  end
end
