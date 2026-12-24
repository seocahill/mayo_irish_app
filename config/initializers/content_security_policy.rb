# Content-Security-Policy, in report-only mode for now (#362): browsers report
# what this policy would block to /csp-reports, which logs one line each and
# sends it to Sentry as a warning (#463), and block nothing. Once two weeks of
# reports are clean from the app's own pages, switch to enforcing by removing
# the report_only line.
#
# Every script and stylesheet is served from this site (#315), so the policy is
# tight: scripts from here or carrying this request's nonce (the importmap and
# the offline page's inline script), nothing loaded as a plugin, no other site
# allowed to frame the app.
module ContentSecurity
  # In production uploads live in the Tigris bucket and Active Storage
  # redirects images there; the editor's direct uploads PUT to it. Both
  # address styles (bucket subdomain and path).
  def self.storage_hosts(env = ENV)
    return [] if env["BUCKET_NAME"].blank? || env["AWS_ENDPOINT_URL_S3"].blank?

    host = URI(env["AWS_ENDPOINT_URL_S3"]).host
    [ "https://#{env["BUCKET_NAME"]}.#{host}", "https://#{host}" ]
  end
end

Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src  :self
    # Inline style attributes (progress bars, the rich-text editor) need
    # 'unsafe-inline'; styles can't run code, so this is the usual trade-off.
    policy.style_src   :self, :unsafe_inline
    policy.font_src    :self, :data
    policy.img_src     :self, :data, :blob, *ContentSecurity.storage_hosts
    # Listening clips, lesson videos and proposal evidence link to audio and
    # video on other https sites; recordings play back from blob: URLs.
    policy.media_src   :self, :https, :data, :blob
    # Lesson embeds (YouTube, Vimeo, Abairt and other https pages).
    policy.frame_src   :self, :https
    policy.connect_src :self, *ContentSecurity.storage_hosts
    policy.worker_src  :self
    policy.manifest_src :self
    policy.object_src  :none
    policy.base_uri    :self
    policy.form_action :self
    policy.frame_ancestors :none
    policy.report_uri  "/csp-reports"
  end

  # A fresh nonce per request, for scripts only: a nonce in style-src would make
  # browsers ignore 'unsafe-inline' and report every style attribute.
  # Turbo Drive keeps the first page's policy but gives scripts it inserts the
  # new page's nonce, so keep inline scripts out of pages that use the
  # application layout (the offline page has its own and is never reached by
  # Turbo). A changed importmap is data-turbo-track="reload", so it reloads the
  # whole page rather than being re-inserted.
  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src]
  config.content_security_policy_report_only = true

  # The microphone is for this site's own recording and speaking pages; nothing
  # else here needs a camera, location, payments or USB, and embeds get none of
  # them. (Rails' permissions_policy still sends the old Feature-Policy header.)
  config.action_dispatch.default_headers["Permissions-Policy"] =
    "microphone=(self), camera=(), geolocation=(), payment=(), usb=()"
end

# The OAuth consent form (MCP connector sign-in) posts to /oauth/authorize,
# which redirects to the client's https redirect_uri; browsers apply
# form-action to that redirect too. Oauth::AuthorizationsController is the
# app's subclass of Doorkeeper's, which the routes use (#446); it's named here
# directly so the policy doesn't depend on which class loads first.
Rails.application.config.to_prepare do
  Oauth::AuthorizationsController.content_security_policy do |policy|
    policy.form_action :self, :https
  end
end
