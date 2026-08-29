source "https://rubygems.org"

ruby "3.3.5"

gem "rails", "~> 8.0"
gem "pg"
gem "puma"
gem "bootsnap", require: false
gem "rack-cors"

gem "redis"
# Sidekiq 8 requires connection_pool >= 3.0. neo4j-ruby-driver 4.4.x
# calls TimedStack.new(size) (positional); connection_pool 3.x only
# accepts size:. Stay on Sidekiq 7 + connection_pool 2.5 until we can
# take neo4j-ruby-driver 6 (Ruby >= 3.4).
gem "sidekiq", "~> 7.3"
gem "connection_pool", "~> 2.5.5"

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
