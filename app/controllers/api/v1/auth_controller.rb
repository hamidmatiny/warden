module Api
  module V1
    class AuthController < BaseController
      skip_before_action :authenticate_api_user!, only: %i[login register]

      rescue_from ActionController::ParameterMissing, with: :render_validation_failed

      def register
        user = User.new(user_params)
        if user.save
          render_session(user, :created)
        else
          render json: {
            error: {
              code: "validation_failed",
              message: user.errors.full_messages.to_sentence
            }
          }, status: :unprocessable_entity
        end
      end

      def login
        user = User.find_for_database_authentication(email: user_params[:email])
        if user&.valid_password?(user_params[:password])
          render_session(user, :ok)
        else
          render json: {
            error: {
              code: "unauthorized",
              message: "Invalid email or password"
            }
          }, status: :unauthorized
        end
      end

      def me
        render json: { data: { email: current_user.email } }, status: :ok
      end

      private

      def user_params
        params.require(:user).permit(:email, :password)
      end

      def render_session(user, status)
        token = user.generate_jwt
        response.set_header("Authorization", "Bearer #{token}")
        render json: { data: { email: user.email, token: token } }, status: status
      end

      def render_validation_failed(exception)
        render json: {
          error: {
            code: "validation_failed",
            message: exception.message
          }
        }, status: :unprocessable_entity
      end
    end
  end
end
