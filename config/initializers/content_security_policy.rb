# Content-Security-Policy, in report-only mode for now (#362): browsers report
# what this policy would block to /csp-reports, which logs one line each, and
# block nothing. Once two weeks of reports are clean from the app's own pages,
# switch to enforcing by removing the report_only line.
#
# Every script and stylesheet is served from this site (#315), so the policy is
# tight: scripts from here or carrying this request's nonce (the importmap and
# the offline page's inline script), nothing loaded as a plugin, no other site
# allowed to frame the app.
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src  :self
    # Inline style attributes (progress bars, the rich-text editor) need
    # 'unsafe-inline'; styles can't run code, so this is the usual trade-off.
    policy.style_src   :self, :unsafe_inline
    policy.font_src    :self, :data
    policy.img_src     :self, :data, :blob
    # Listening clips, lesson videos and proposal evidence link to audio and
    # video on other https sites; recordings play back from blob: URLs.
    policy.media_src   :self, :https, :data, :blob
    # Lesson embeds (YouTube, Vimeo, Abairt and other https pages).
    policy.frame_src   :self, :https
    policy.connect_src :self
    policy.worker_src  :self
    policy.manifest_src :self
    policy.object_src  :none
    policy.base_uri    :self
    policy.form_action :self
    policy.frame_ancestors :none
    policy.report_uri  "/csp-reports"
  end

  # A fresh nonce per request for scripts only: a nonce in style-src would make
  # browsers ignore 'unsafe-inline' and report every style attribute. Turbo
  # copies the page's nonce (csp_meta_tag) onto scripts it inserts.
  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src]
  config.content_security_policy_report_only = true

  # The microphone is for this site's own recording and speaking pages; nothing
  # else here needs a camera, location, payments or USB, and embeds get none of
  # them. (Rails' permissions_policy still sends the old Feature-Policy header.)
  config.action_dispatch.default_headers["Permissions-Policy"] =
    "microphone=(self), camera=(), geolocation=(), payment=(), usb=()"
end
