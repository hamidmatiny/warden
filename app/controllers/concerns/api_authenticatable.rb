module ApiAuthenticatable
  extend ActiveSupport::Concern

  included do
    before_action :authenticate_api_user!
  end

  private

  def authenticate_api_user!
    token = bearer_token
    unless token
      return render_unauthorized("Missing or invalid Authorization header")
    end

    payload = decode_bearer_token(token)
    user = User.find_by(id: payload["sub"])

    if user.nil? || jwt_revoked?(payload, user)
      return render_unauthorized("Invalid or expired token")
    end

    @current_user = user
  rescue JWT::DecodeError, JWT::ExpiredSignature, JWT::VerificationError
    render_unauthorized("Invalid or expired token")
  end

  def current_user
    @current_user
  end

  def bearer_token
    header = request.authorization.presence || request.headers["Authorization"].presence
    return if header.blank?

    scheme, token = header.split(" ", 2)
    token.presence if scheme&.casecmp("Bearer")&.zero?
  end

  def decode_bearer_token(token)
    Warden::JWTAuth::TokenDecoder.new.call(token)
  end

  def jwt_revoked?(payload, user)
    # devise-jwt 0.13 defines this on the including model (User), not on the module.
    user.class.jwt_revoked?(payload, user)
  end

  def render_unauthorized(message)
    render json: { error: { code: "unauthorized", message: message } }, status: :unauthorized
  end
end
