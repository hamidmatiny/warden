require "spec_helper"
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
abort("The Rails environment is running in production mode!") if Rails.env.production?
require "rspec/rails"

Rails.root.glob("spec/support/**/*.rb").sort.each { |path| require path }

begin
  ActiveRecord::Base.connection
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  abort e.to_s.strip
rescue ActiveRecord::ConnectionNotEstablished => e
  abort <<~MSG
    RSpec could not connect to Postgres, so no examples were collected
    (this looks like "0 examples, 0 failures" plus errors outside examples).
    Start the stack (docker compose up) or a local server on port #{ENV.fetch('POSTGRES_PORT', 9432)}.
    #{e.message}
  MSG
end

RSpec.configure do |config|
  config.fixture_paths = [Rails.root.join("spec/fixtures")]
  config.use_transactional_fixtures = false
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!
end
