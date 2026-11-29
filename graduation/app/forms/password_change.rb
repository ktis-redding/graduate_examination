# パスワード変更フォームの検証と保存
#   1. 現在のパスワードが正しいこと  2. 新しいパスワードが入力されていること
#   3. User モデルの検証（文字数・確認用との一致）
# エラーは最初に見つかったものだけを出す（以前の画面と同じ）。
class PasswordChange
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :current_password, :string
  attribute :password, :string
  attribute :password_confirmation, :string

  validate :validate_change

  def initialize(user:, **attributes)
    @user = user
    super(**attributes)
  end

  def save
    return false if invalid?
    return true if @user.update(password: password, password_confirmation: password_confirmation)

    errors.add(:base, @user.errors.full_messages.join(" / "))
    # 保存できなかった新しいパスワードがメモリ上のユーザーに残らないよう元に戻す
    # （password = nil は password_digest も空にするので、その後で restore_attributes する）
    @user.password = nil
    @user.password_confirmation = nil
    @user.restore_attributes
    false
  end

  private

  def validate_change
    if @user.password_digest.blank? || !@user.authenticate(current_password.to_s)
      errors.add(:base, "現在のパスワードが正しくありません。")
    elsif password.blank?
      errors.add(:base, "新しいパスワードを入力してください。")
    end
  end
end
