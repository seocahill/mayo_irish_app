# Keep passwords, emails, tokens and the like out of the logs and out of error
# reports (config/initializers/sentry.rb applies the same list). Partial
# matches: :passw also filters :password_confirmation.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn, :cvv, :cvc
]
