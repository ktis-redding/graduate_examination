# メンバー（関連・検証・認証のみ）。一覧の検索は MemberSearch（app/queries）
class User < ApplicationRecord
  # パスワードはログインする管理者だけが持つ（一般メンバーは未設定でよい）
  has_secure_password validations: false

  # 会議に参加中・TODO を担当中のメンバーは削除させない（エラーメッセージを出すため DB の RESTRICT より先に確認する）
  has_many :participations, dependent: :restrict_with_error
  has_many :meetings, through: :participations
  has_many :todos, dependent: :restrict_with_error

  # 保存・検索の両方で、前後の空白を除いて小文字にそろえる（DB のトリガーと同じ）
  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :name, presence: true, length: { maximum: 50 }
  validates :email, presence: true, uniqueness: true,
                    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 4, maximum: 72 }, confirmation: true, allow_nil: true

  # パスワード未設定のユーザーは常にログイン不可
  def self.authenticate_by_email(email, password)
    user = find_by(email: email.to_s)
    user if user&.password_digest.present? && user.authenticate(password)
  end
end
