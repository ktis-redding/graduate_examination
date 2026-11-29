# 会議（関連・検証のみ）。一覧の検索は MeetingSearch（app/queries）
class Meeting < ApplicationRecord
  # 会議を削除したときの参加者・TODO の削除は DB の ON DELETE CASCADE が行う（1行ずつ削除しない）
  has_many :participations, dependent: nil
  has_many :users, through: :participations
  has_many :todos, dependent: nil

  validates :title, presence: true, length: { maximum: 100 }
  validates :held_on, presence: true
end
