source 'https://rubygems.org'

gem 'actiontext'
gem 'bootsnap', require: false
gem 'csv'
gem 'image_processing', '~> 2.3'
gem 'importmap-rails'
gem 'jbuilder'
gem 'propshaft'
gem 'puma', '>= 5.0'
gem 'rails', '~> 8.0'
gem 'ruby-openai'
gem 'solid_cache'
gem 'solid_queue'
gem 'sqlite3', '>= 2.1'
gem 'stimulus-rails'
gem 'tailwindcss-rails'
gem 'turbo-rails'
gem 'tzinfo-data', platforms: %i[windows jruby]

group :development, :test do
  gem 'brakeman', require: false
  gem 'bundler-audit', require: false
  gem 'debug', platforms: %i[mri windows], require: 'debug/prelude'
  gem 'rubocop-rails-omakase', require: false
  gem 'i18n-tasks', require: false
end

group :test do
  gem 'webmock'
end

group :development do
  gem 'web-console'
end

gem "lexxy", "~> 1.0.4"

gem "dockerfile-rails", ">= 1.7", group: :development

gem "litestream", "~> 0.16.1"

gem "aws-sdk-s3", "~> 1.247", require: false

gem "bcrypt", "~> 3.1"

# MCP server + OAuth 2.1 provider for the claude.ai web connector
gem "mcp", "~> 1.13.1"
gem "doorkeeper", "~> 5.9"
gem "paper_trail", "~> 17.0"

gem "fsrs", "~> 0.9.2"

# Error reporting (#357). Off unless SENTRY_DSN is set; see config/initializers/sentry.rb.
gem "sentry-ruby", "~> 6.0"
gem "sentry-rails", "~> 6.0"
