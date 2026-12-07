require "test_helper"

# Content-Security-Policy in report-only mode and the Permissions-Policy (#362).
class CspReportsControllerTest < ActionDispatch::IntegrationTest
  test "every page sends a report-only policy with a fresh script nonce" do
    get new_session_path
    policy = response.headers["Content-Security-Policy-Report-Only"]

    assert_nil response.headers["Content-Security-Policy"], "report-only until the reports are clean"
    assert_match(/default-src 'self'/, policy)
    assert_match(/script-src 'self' 'nonce-[^']+'/, policy)
    assert_match(/object-src 'none'/, policy)
    assert_match(/frame-ancestors 'none'/, policy)
    assert_match(%r{report-uri /csp-reports}, policy)
    assert_no_match(/style-src[^;]*nonce/, policy, "a style nonce would cancel 'unsafe-inline'")

    nonce = policy[/'nonce-([^']+)'/, 1]
    assert_select "meta[name=csp-nonce][content=?]", nonce
    assert_select "script[type=importmap][nonce=?]", nonce

    get new_session_path
    assert_not_equal nonce, response.headers["Content-Security-Policy-Report-Only"][/'nonce-([^']+)'/, 1]
  end

  test "the microphone is allowed for this site only, the rest for nobody" do
    get new_session_path
    assert_equal "microphone=(self), camera=(), geolocation=(), payment=(), usb=()", response.headers["Permissions-Policy"]
  end

  test "the offline page's inline script carries the nonce" do
    get offline_path
    nonce = response.headers["Content-Security-Policy-Report-Only"][/'nonce-([^']+)'/, 1]
    assert_select "script:not([type]):not([src])" do |scripts|
      scripts.each { |script| assert_equal nonce, script["nonce"] }
    end
  end

  test "a report-uri report is logged as one line without query strings or tokens" do
    report = { "csp-report" => {
      "document-uri" => "https://mayo.example/passwords/RESETTOKEN99/edit?email=a@b.ie",
      "violated-directive" => "script-src-elem", "effective-directive" => "script-src-elem",
      "blocked-uri" => "https://evil.example/x.js?steal=1", "source-file" => "https://evil.example/x.js", "line-number" => 4
    } }

    lines = capture_warnings { post csp_reports_path, params: report.to_json, headers: { "Content-Type" => "application/csp-report" } }

    assert_response :no_content
    assert_equal [ "CSP report-only: directive=script-src-elem blocked=https://evil.example page=/passwords/[FILTERED]/edit source=https://evil.example:4" ], lines
  end

  test "a Reporting API report is logged too, and junk is ignored" do
    reports = [ { "type" => "csp-violation", "body" => { "documentURL" => "https://www.example.com/lessons/3", "effectiveDirective" => "media-src", "blockedURL" => "inline" } },
                { "type" => "deprecation", "body" => {} } ]

    lines = capture_warnings { post csp_reports_path, params: reports.to_json, headers: { "Content-Type" => "application/reports+json" } }
    assert_equal [ "CSP report-only: directive=media-src blocked=inline page=/lessons/3" ], lines

    lines = capture_warnings { post csp_reports_path, params: "not json", headers: { "Content-Type" => "application/csp-report" } }
    assert_response :no_content
    assert_empty lines
  end

  test "the OAuth consent form may post to the client's https redirect" do
    sign_in_as(users(:admin))
    get oauth_authorization_path(response_type: "code", client_id: "anything")

    assert_match(/form-action 'self' https:/, response.headers["Content-Security-Policy-Report-Only"])
    get new_session_path
    assert_match(/form-action 'self';/, response.headers["Content-Security-Policy-Report-Only"])
  end

  test "the storage bucket is allowed for images and direct uploads when configured" do
    hosts = ContentSecurity.storage_hosts("BUCKET_NAME" => "mayo-bucket", "AWS_ENDPOINT_URL_S3" => "https://fly.storage.tigris.dev")
    assert_empty ContentSecurity.storage_hosts({})
    assert_equal [ "https://mayo-bucket.fly.storage.tigris.dev", "https://fly.storage.tigris.dev" ], hosts
  end

  test "hostile reports are logged safely or ignored, never a server error" do
    bodies = [
      { "csp-report" => { "line-number" => [ 1 ], "source-file" => "https://x.example/a.js", "blocked-uri" => { "a" => 1 }, "document-uri" => 5 } },
      { "csp-report" => { "violated-directive" => "script-src x page=/admin\nFAKE", "blocked-uri" => "inline" } },
      { "csp-report" => [ 1, 2 ] }, [ 1, "x", nil, { "type" => "csp-violation", "body" => "str" } ], "x" * 40_000, 42
    ]

    lines = capture_warnings do
      bodies.each do |body|
        post csp_reports_path, params: body.to_json, headers: { "Content-Type" => "application/csp-report" }
        assert_response :no_content
      end
    end

    assert lines.all? { |line| line.count("=") <= 4 && !line.include?("\n") }, lines.inspect
    assert_includes lines, "CSP report-only: directive=script-srcxpage/adminFAKE blocked=inline page=-"
  end

  test "only browser report formats are accepted" do
    post csp_reports_path, params: { a: 1 }.to_json, headers: { "Content-Type" => "application/json" }
    assert_response :unsupported_media_type
  end

  test "reports are rate limited per address" do
    # Tests use a null cache, so make it count as production's file store does.
    store = CspReportsController.cache_store
    counts = Hash.new(0)
    store.define_singleton_method(:increment) { |key, by = 1, **| counts[key] += by }

    61.times { post csp_reports_path, params: "{}", headers: { "Content-Type" => "application/csp-report" } }
    assert_response :too_many_requests
  ensure
    store.singleton_class.send(:remove_method, :increment)
  end

  test "reports need no sign-in and no CSRF token" do
    with_forgery_protection do
      post csp_reports_path, params: "{}", headers: { "Content-Type" => "application/csp-report" }
    end
    assert_response :no_content
  end

  private
    def capture_warnings
      logger, sink = Rails.logger, StringIO.new
      Rails.logger = ActiveSupport::Logger.new(sink)
      yield
      sink.string.lines.map(&:chomp).grep(/\ACSP/)
    ensure
      Rails.logger = logger
    end

    def with_forgery_protection
      original = ActionController::Base.allow_forgery_protection
      ActionController::Base.allow_forgery_protection = true
      yield
    ensure
      ActionController::Base.allow_forgery_protection = original
    end
end
