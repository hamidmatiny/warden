# Gems are `require: false` in the Gemfile so boot works before this stage.
require "devise"
require "devise/jwt"
require "devise/orm/active_record"

# The Rails app module is also named Warden. Requiring the warden gem reopens
# that module; Warden::Application (Rails) and Warden::Manager / JWTAuth (gem)
# coexist. Do not rename either.
jwt_secret = ENV.fetch("DEVISE_JWT_SECRET_KEY") { Rails.application.secret_key_base }

Devise.setup do |config|
  config.mailer_sender = "warden@localhost"
  config.secret_key = Rails.application.secret_key_base
  config.case_insensitive_keys = [ :email ]
  config.strip_whitespace_keys = [ :email ]
  config.skip_session_storage = [ :http_auth, :params_auth ]
  config.stretches = Rails.env.test? ? 1 : 12
  config.password_length = 6..128
  config.email_regexp = /\A[^@\s]+@[^@\s]+\z/
  config.navigational_formats = []
  config.http_authenticatable = false
  config.sign_out_via = :delete
  config.responder.error_status = :unprocessable_entity
  config.responder.redirect_status = :see_other

  config.jwt do |jwt|
    jwt.secret = jwt_secret
    jwt.expiration_time = 1.day.to_i
    jwt.dispatch_requests = [
      [ "POST", %r{^/api/v1/auth/login$} ],
      [ "POST", %r{^/api/v1/auth/register$} ]
    ]
    jwt.revocation_requests = []
  end
end

# Auth routes are custom (no devise_for). Pin warden-jwt_auth so User#generate_jwt
# and ApiAuthenticatable decode with the same secret and JTI strategy.
Warden::JWTAuth.configure do |config|
  config.secret = jwt_secret
  config.algorithm = "HS256"
  config.expiration_time = 1.day.to_i
  config.dispatch_requests = [
    [ "POST", %r{^/api/v1/auth/login$} ],
    [ "POST", %r{^/api/v1/auth/register$} ]
  ]
  config.revocation_requests = []
end

Rails.application.config.after_initialize do
  Warden::JWTAuth.configure do |config|
    config.mappings = { user: User }
    config.revocation_strategies = { user: User }
  end
end
