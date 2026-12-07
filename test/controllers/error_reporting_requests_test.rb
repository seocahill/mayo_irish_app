require "test_helper"
require "sentry/rails/error_subscriber"

# End to end through the middleware (#357): an error in a real request reaches
# Sentry with the learner's numeric id and nothing else that identifies them,
# and secrets in the path (password reset links) are masked.
class ErrorReportingRequestsTest < ActionDispatch::IntegrationTest
  # Kept up here: Sentry sends a few lines of source around each stack frame,
  # so the leak checks must not look for words that appear next to the frames.
  SEARCH = "zebrapuzzle answer"
  REFERER = "https://mayo.example/search?q=quokkaword"
  RESET_TOKEN = "XYZRESETTOKEN123"
  EMAIL = "someone@example.com"
  PASSWORD = "hunter2hunter2"
  LEAKS = [ "zebrapuzzle", "quokkaword", RESET_TOKEN, "session_id" ].freeze

  setup do
    ENV["SENTRY_DSN"] = "https://key@o1.ingest.sentry.io/1"
    Sentry.init do |config|
      ErrorReporting.configure(config)
      config.enabled_environments = %w[test]
      config.transport.transport_class = Sentry::DummyTransport
      config.background_worker_threads = 0
    end
  end

  teardown do
    Sentry.close
    ENV.delete("SENTRY_DSN")
  end

  test "an error on a signed-in page is reported with the user's id only" do
    user = users(:two)
    sign_in_as(user)

    raising(DailyPath, :new, "boom for #{user.email_address}") do
      assert_raises(RuntimeError) { get root_path(q: SEARCH), headers: { "Referer" => REFERER } }
    end

    event = reported_events.sole
    json = event.to_json_compatible.to_json
    assert_equal({ id: user.id }, event.user)
    assert_includes json, "boom for [email]"
    [ user.email_address, *LEAKS ].each { |leak| assert_not_includes json, leak }
  end

  test "a password reset token in the path never reaches Sentry" do
    raising(User, :find_by_password_reset_token!, "lookup failed") do
      assert_raises(RuntimeError) { get edit_password_path(RESET_TOKEN) }
    end

    json = reported_events.sole.to_json_compatible.to_json
    LEAKS.each { |leak| assert_not_includes json, leak }
    assert_includes json, "/passwords/[FILTERED]/edit"
  end

  test "errors the app reports itself are scrubbed too" do
    Rails.error.subscribe(subscriber = Sentry::Rails::ErrorSubscriber.new)
    Rails.error.report(RuntimeError.new("failed for #{EMAIL}"), handled: true, context: { password: PASSWORD })

    json = reported_events.sole.to_json_compatible.to_json
    assert_includes json, "failed for [email]"
    assert_not_includes json, EMAIL
    assert_not_includes json, PASSWORD
  ensure
    Rails.error.unsubscribe(subscriber) if subscriber
  end

  private
    # Make klass.method raise for the duration of the block.
    def raising(klass, method, message)
      original = klass.method(method)
      klass.define_singleton_method(method) { |*| raise message }
      yield
    ensure
      klass.singleton_class.send(:remove_method, method)
      klass.define_singleton_method(method, original) unless klass.respond_to?(method)
    end

    def reported_events
      Sentry.get_current_client.transport.events
    end
end
