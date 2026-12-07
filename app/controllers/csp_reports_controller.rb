# Where browsers send Content-Security-Policy violation reports (#362). While
# the policy is report-only, each report becomes one log line, so the policy
# can be checked against real pages before it is enforced. Nothing is stored,
# and only what is needed to fix the policy is logged: the directive, the
# blocked source's origin and the page path (no query strings).
class CspReportsController < ActionController::Base
  MAX_BODY = 16.kilobytes

  skip_forgery_protection
  # Browsers send application/csp-report or application/reports+json, which
  # Rails leaves unparsed; anything else isn't a browser report.
  before_action -> { head :unsupported_media_type }, unless: -> { request.media_type.in?(%w[application/csp-report application/reports+json]) }
  rate_limit to: 60, within: 1.minute, with: -> { head :too_many_requests }

  def create
    reports.first(10).each { |report| Rails.logger.warn("CSP report-only: #{describe(report)}") }
    head :no_content
  end

  private
    # Both formats: report-uri ({"csp-report": {...}}) and the Reporting API
    # ([{ "type": "csp-violation", "body": {...} }]).
    def reports
      json = JSON.parse(request.body.read(MAX_BODY).to_s)
      case json
      when Hash then [ json["csp-report"] ].compact
      when Array then json.filter_map { |r| r["body"] if r.is_a?(Hash) && r["type"] == "csp-violation" }
      else []
      end.select { |r| r.is_a?(Hash) }
    rescue JSON::ParserError
      []
    end

    def describe(report)
      directive = report["effective-directive"] || report["effectiveDirective"] || report["violated-directive"]
      blocked = report["blocked-uri"] || report["blockedURL"]
      page = report["document-uri"] || report["documentURL"]
      source = report["source-file"] || report["sourceFile"]
      line = report["line-number"] || report["lineNumber"]

      [ "directive=#{clean(directive)}", "blocked=#{origin(blocked)}", "page=#{path(page)}",
        ("source=#{origin(source)}#{path(source) if same_site?(source)}:#{line.to_s.to_i}" if source.present?) ].compact.join(" ")
    end

    # A keyword like "inline" or "eval", or just the scheme and host.
    def origin(value)
      uri = parse(value)
      return clean(value) unless uri&.scheme
      uri.host ? "#{uri.scheme}://#{uri.host}" : "#{uri.scheme}:"
    end

    def path(value)
      clean(ErrorReporting.clean_url(parse(value)&.path))
    end

    def same_site?(value)
      parse(value)&.host == request.host
    end

    def parse(value)
      URI.parse(value.to_s)
    rescue URI::InvalidURIError
      nil
    end

    def clean(value)
      value.to_s.gsub(/[^\w\-.:\/'\[\]]/, "").first(120).presence || "-"
    end
end
