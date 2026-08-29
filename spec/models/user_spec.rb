require "rails_helper"

RSpec.describe User, type: :model do
  subject { create(:user) }

  it { is_expected.to validate_presence_of(:email) }
  it { is_expected.to validate_uniqueness_of(:email).case_insensitive }

  # Devise :validatable already adds presence of password when password_required?
  # (new records). shoulda-matchers against a persisted subject skip that check.
  it { expect(build(:user)).to validate_presence_of(:password) }

  it "does not allow two users with the same email" do
    create(:user, email: "op@example.com")
    duplicate = build(:user, email: "op@example.com")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:email]).to include("has already been taken")
  end

  it "treats email uniqueness as case-insensitive" do
    create(:user, email: "op@example.com")
    duplicate = build(:user, email: "OP@example.com")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:email]).to be_present
  end

  it "rejects a blank email" do
    user = build(:user, email: "")

    expect(user).not_to be_valid
    expect(user.errors[:email]).to be_present
  end

  it "rejects an email without an @" do
    user = build(:user, email: "not-an-email")

    expect(user).not_to be_valid
    expect(user.errors[:email]).to be_present
  end

  it "rejects a password shorter than 6 characters" do
    user = build(:user, password: "short")

    expect(user).not_to be_valid
    expect(user.errors[:password]).to be_present
  end

  it "does not persist a user without a password" do
    user = build(:user, password: nil)

    expect(user.save).to be(false)
    expect(User.where(email: user.email)).to be_empty
  end

  it "authenticates with the correct password" do
    user = create(:user, email: "op@example.com", password: "password123")

    expect(user.valid_password?("password123")).to be(true)
  end

  it "does not authenticate with the wrong password" do
    user = create(:user, email: "op@example.com", password: "password123")

    expect(user.valid_password?("wrong-password")).to be(false)
  end

  it "assigns a unique jti on create" do
    first = create(:user)
    second = create(:user)

    expect(first.jti).to be_present
    expect(second.jti).to be_present
    expect(first.jti).not_to eq(second.jti)
  end

  it "issues a JWT that decodes back to the user" do
    user = create(:user, email: "op@example.com")
    token = user.generate_jwt
    payload = Warden::JWTAuth::TokenDecoder.new.call(token)

    expect(payload["sub"].to_s).to eq(user.id.to_s)
    expect(payload["jti"]).to eq(user.jti)
  end
end
