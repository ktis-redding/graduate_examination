# 会議の参加者・参加者候補の取得（DB アクセス）
module ParticipantsQuery
  module_function

  # 会議の参加者（参加した順）。TODO の担当者の選択肢に使う
  def participants(meeting)
    meeting.users.order("participations.id")
  end

  # まだ参加していないメンバー（参加者追加の選択肢）。サブクエリで1回の問い合わせにする
  def candidates(meeting)
    User.where.not(id: meeting.participations.select(:user_id)).order(:id)
  end
end
