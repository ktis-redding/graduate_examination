# 会議の参加者（関連・検証のみ）
# 参加者を外したときの担当 TODO の削除は、DB の複合外部キー（ON DELETE CASCADE）が行う
class Participation < ApplicationRecord
  belongs_to :meeting, touch: true
  belongs_to :user

  validates :user_id, uniqueness: { scope: :meeting_id }
end
