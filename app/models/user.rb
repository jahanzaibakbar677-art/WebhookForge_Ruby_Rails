class User < ApplicationRecord
  has_secure_password

  enum role: { member: 0, admin: 1 }, _default: :member

  has_many :api_keys, dependent: :destroy
  has_many :endpoints, dependent: :destroy
  has_many :events, dependent: :destroy

  before_save :downcase_email

  validates :email, presence: true, uniqueness: { case_sensitive: false },
                     format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 12 }, if: -> { password.present? }
  validates :password, format: {
    with: /\A(?=.*[a-z])(?=.*[A-Z])(?=.*\d).+\z/,
    message: "must include an uppercase letter, a lowercase letter, and a digit"
  }, if: -> { password.present? }

  private

  def downcase_email
    self.email = email.downcase
  end
end
