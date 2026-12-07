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
