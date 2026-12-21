# Error reporting to Sentry (#357).
#
# Off unless SENTRY_DSN is set, so development, test and the preview app send
# nothing. Errors only (no performance tracing yet). Learners' personal data
# stays in the app: no IPs, cookies, request bodies, query strings or
# breadcrumbs, emails are masked in messages, and the only thing that says who
# hit the error is their numeric user id.
module ErrorReporting
  EMAIL = /[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/i
  # Request headers worth keeping to understand an error; everything else
  # (Authorization, cookies, forwarding IPs, custom headers) is dropped.
  HEADERS = %w[Accept Content-Type Host Referer Turbo-Frame User-Agent X-Request-Id].freeze
  # Path segments that are secrets: password reset links, Active Storage disk keys.
  SECRET_PATHS = %r{(/passwords/|/rails/active_storage/[^/]+/)[^/?#]+}

  module_function

  def enabled?
    ENV["SENTRY_DSN"].present?
  end

  def configure(config)
    config.dsn = ENV["SENTRY_DSN"]
    collect_no_personal_data(config.data_collection)
    config.breadcrumbs_logger = []
    # No performance tracing: leave traces_sample_rate unset (0.0 would still
    # switch tracing on), and add no trace headers to calls to ABAIR or OpenAI.
    config.propagate_traces = false
    config.enabled_environments = %w[production]
    # Errors the app reports itself with Rails.error.report go to Sentry too.
    config.rails.register_error_subscriber = true
    # The Docker build bakes in the deployed commit (fly-deploy.yml).
    config.release = ENV["GIT_SHA"].presence
    config.before_send = ->(event, _hint) { scrub(event) }
  end

  # Sentry 7 deprecates send_default_pii in favour of data_collection. Its
  # defaults are conservative today, but a bare DataCollection would collect
  # user details, cookies, request bodies and query strings, so say what we
  # want rather than rely on the deprecated switch: nothing personal, and only
  # the request headers in HEADERS (scrub below is the second line of defence).
  def collect_no_personal_data(collection)
    collection.user_info = false
    collection.cookies = false
    collection.http_headers.request.mode = :allow_list
    collection.http_headers.request.terms = HEADERS
    collection.http_headers.response = false
    collection.http_bodies = []
    collection.url_query_params = false
    collection.graphql.document = false
    collection.graphql.variables = false
    collection.database_query_data = false
    collection.queues = false # no job arguments (the password-reset job's carry a user)
    collection.stack_frame_variables = false
  end

  # Tag the error with who hit it, by numeric id only.
  def identify(user_id)
    Sentry.set_user(id: user_id) if user_id && defined?(Sentry) && Sentry.initialized?
  end

  def scrub(event)
    if (request = event.request)
      request.data = nil
      request.cookies = nil
      request.query_string = nil
      request.url = clean_url(request.url)
      request.headers = (request.headers || {}).slice(*HEADERS)
      request.headers["Referer"] = clean_url(request.headers["Referer"]) if request.headers["Referer"]
      request.env = {}
    end
    event.user = event.user&.slice(:id, "id") || {}
    event.breadcrumbs = nil
    event.transaction = clean_url(event.transaction) if event.transaction.is_a?(String)
    event.message = mask(event.message) if event.message.is_a?(String)
    event.exception&.values&.each { |e| e.value = mask(e.value) if e.value.is_a?(String) }
    event.extra = filter(event.extra)
    event.contexts = filter(event.contexts)
    event.tags = filter(event.tags)
    event
  end

  # Drop the query string (search text, emails) and mask secret path segments.
  def clean_url(url)
    url&.split("?")&.first&.gsub(SECRET_PATHS, '\\1[FILTERED]')
  end

  def mask(text)
    text.gsub(EMAIL, "[email]")
  end

  def filter(hash)
    return hash if hash.blank?
    filtered = parameter_filter.filter(hash)
    filtered.deep_transform_values { |v| v.is_a?(String) ? mask(v) : v }
  end

  def parameter_filter
    @parameter_filter ||= ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
  end
end

Sentry.init { |config| ErrorReporting.configure(config) } if ErrorReporting.enabled?
