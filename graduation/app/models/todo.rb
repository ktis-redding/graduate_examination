# TODO（関連・検証・保存のみ）
#   期限切れの判定・並び順 → TodoRules（app/rules）
#   一覧の取得             → TodoBoard（app/queries）
class Todo < ApplicationRecord
  belongs_to :meeting, touch: true
  belongs_to :user

  validates :title, presence: true, length: { maximum: 200 }
  validate :user_must_participate

  def completed?
    TodoRules.completed?(self)
  end

  def toggle_completion!
    update!(completed_at: completed? ? nil : Time.current)
  end

  private

  def user_must_participate
    return if meeting.nil? || user.nil?

    errors.add(:user, "はこの会議の参加者から選択してください") unless meeting.participations.exists?(user_id: user.id)
  end
end
