require "test_helper"

# Error reporting to Sentry (#357): off without a DSN, and nothing that
# identifies a learner beyond their numeric id ever leaves the app.
class ErrorReportingTest < ActiveSupport::TestCase
  EMAIL = "learner@example.com"

  teardown { Sentry.close if Sentry.initialized? }

  test "is off without a DSN, so tests and development send nothing" do
    assert_nil ENV["SENTRY_DSN"]
    assert_not ErrorReporting.enabled?
    assert_not Sentry.initialized?
  end

  test "identifying a user without Sentry running does nothing" do
    assert_nothing_raised { ErrorReporting.identify(1) }
  end

  test "configures errors only, without personal data" do
    config = Sentry::Configuration.new
    with_env("SENTRY_DSN" => "https://key@o1.ingest.sentry.io/1", "GIT_SHA" => "abc123") do
      ErrorReporting.configure(config)
    end

    assert_not config.send_default_pii
    collection = config.data_collection
    assert_not collection.user_info
    assert_equal :off, collection.cookies.mode
    assert_equal :off, collection.url_query_params.mode
    assert_equal :off, collection.http_headers.response.mode
    assert_equal :allow_list, collection.http_headers.request.mode
    assert_empty collection.http_bodies
    assert_not collection.collect_incoming_http_body?
    assert_not collection.database_query_data
    assert_not collection.queues
    assert_not collection.graphql.document
    assert_not collection.graphql.variables
    assert_not collection.collect_stack_frame_variables?
    assert_not config.tracing_enabled?
    assert_equal false, config.propagate_traces
    assert_equal [], config.breadcrumbs_logger
    assert_equal %w[production], config.enabled_environments
    assert_equal "abc123", config.release
    assert config.rails.register_error_subscriber
    assert config.before_send
  end

  test "scrub strips the request body, cookies, IPs, emails and everything but the user id" do
    config = Sentry::Configuration.new
    config.send_default_pii = true # the worst case: scrub must not rely on the SDK default
    event = Sentry::ErrorEvent.new(configuration: config)
    env = Rack::MockRequest.env_for(
      "https://mayo.example/session?email=#{EMAIL}",
      method: "POST", input: "email=#{EMAIL}&password=secret1",
      "HTTP_COOKIE" => "session_id=abc", "HTTP_AUTHORIZATION" => "Bearer tok123",
      "HTTP_X_FORWARDED_FOR" => "203.0.113.9", "REMOTE_ADDR" => "203.0.113.9",
      "HTTP_USER_AGENT" => "Phone"
    )
    event.rack_env = env
    event.user = { id: 7, email: EMAIL, ip_address: "203.0.113.9", username: "Máire" }
    event.add_exception_interface(RuntimeError.new("No account for #{EMAIL}"), mechanism: Sentry::Mechanism.new)
    event.message = "Failed for #{EMAIL}"
    event.extra = { password: "secret1", note: "sent to #{EMAIL}", lesson_id: 3 }
    event.contexts = { "rails.error" => { token: "tok123", path: "/lessons/3" } }
    event.request.headers["Referer"] = "https://mayo.example/search?q=my+private+answer"
    event.transaction = "/passwords/resettoken456/edit"

    json = ErrorReporting.scrub(event).to_json_compatible.to_json

    [ EMAIL, "secret1", "tok123", "session_id", "203.0.113.9", "Máire", "private", "resettoken456" ].each do |leak|
      assert_not_includes json, leak
    end
    assert_equal({ id: 7 }, event.user)
    assert_equal "https://mayo.example/session", event.request.url
    assert_equal({ "User-Agent" => "Phone", "Referer" => "https://mayo.example/search" }, event.request.headers.except("Host"))
    assert_equal "/passwords/[FILTERED]/edit", event.transaction
    assert_includes json, "No account for [email]"
    assert_equal 3, event.extra[:lesson_id]
    assert_equal "/lessons/3", event.contexts["rails.error"][:path]
  end

  test "even before scrub, the SDK collects no cookies, body, query string or personal headers" do
    config = Sentry::Configuration.new
    with_env("SENTRY_DSN" => "https://key@o1.ingest.sentry.io/1") { ErrorReporting.configure(config) }
    event = Sentry::ErrorEvent.new(configuration: config)
    event.rack_env = Rack::MockRequest.env_for(
      "https://mayo.example/session?email=#{EMAIL}",
      method: "POST", input: "email=#{EMAIL}&password=secret1",
      "HTTP_COOKIE" => "session_id=abc", "HTTP_X_FORWARDED_FOR" => "203.0.113.9", "REMOTE_ADDR" => "203.0.113.9",
      "HTTP_USER_AGENT" => "Phone"
    )

    json = event.to_json_compatible.to_json

    [ EMAIL, "secret1", "session_id", "203.0.113.9" ].each { |leak| assert_not_includes json, leak }
    assert_equal "Phone", event.request.headers["User-Agent"]
  end

  test "a reported error reaches the transport scrubbed" do
    with_env("SENTRY_DSN" => "https://key@o1.ingest.sentry.io/1") do
      Sentry.init do |config|
        ErrorReporting.configure(config)
        config.enabled_environments = %w[test]
        config.transport.transport_class = Sentry::DummyTransport
        config.background_worker_threads = 0
      end
    end
    Sentry.set_user(id: 9, email: EMAIL)

    Sentry.capture_exception(RuntimeError.new("boom for #{EMAIL}"), extra: { password: "secret1" })

    events = Sentry.get_current_client.transport.events
    assert_equal 1, events.size
    json = events.first.to_json_compatible.to_json
    assert_includes json, "boom for [email]"
    assert_not_includes json, EMAIL
    assert_not_includes json, "secret1"
  end

  private
    def with_env(vars)
      old = vars.keys.to_h { |k| [ k, ENV[k] ] }
      vars.each { |k, v| ENV[k] = v }
      yield
    ensure
      old.each { |k, v| ENV[k] = v }
    end
end
