source "https://rubygems.org"

ruby "3.3.5"

gem "rails", "~> 8.0"
gem "pg"
gem "puma"
gem "bootsnap", require: false
gem "rack-cors"

gem "redis"
gem "sidekiq"

# Phase B search/graph — require from those services, not at boot.
gem "elasticsearch", "~> 8", require: false
gem "neo4j-ruby-driver", require: false

# Phase B4 owns devise.rb and the User model. Keep boot working until then.
gem "devise", require: false
gem "devise-jwt", require: false

group :development, :test do
  gem "debug"
  gem "rspec-rails"
  gem "factory_bot_rails"
  gem "shoulda-matchers"
  gem "database_cleaner-active_record"
end

group :development do
  gem "web-console"
end
