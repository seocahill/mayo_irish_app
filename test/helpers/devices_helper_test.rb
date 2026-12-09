require "test_helper"

class DevicesHelperTest < ActionView::TestCase
  test "names a device by its browser and system" do
    assert_equal "Safari on iPhone", device_name(DevicesControllerTest::IPHONE)
    assert_equal "Chrome on Windows", device_name(DevicesControllerTest::WINDOWS_CHROME)
    assert_equal "Firefox on Android",
                 device_name("Mozilla/5.0 (Android 14; Mobile; rv:127.0) Gecko/127.0 Firefox/127.0")
    assert_equal "Edge on Windows",
                 device_name("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36 Edg/126.0.0.0")
    assert_equal "Chrome on iPhone",
                 device_name("Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) CriOS/126.0.6478.54 Mobile/15E148 Safari/604.1")
    assert_equal "Safari on Mac",
                 device_name("Mozilla/5.0 (Macintosh; Intel Mac OS X 14_5) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Safari/605.1.15")
  end

  test "falls back plainly when the browser didn't say" do
    assert_equal "A browser", device_name(nil)
    assert_equal "A browser", device_name("curl/8.4.0")
  end
end
