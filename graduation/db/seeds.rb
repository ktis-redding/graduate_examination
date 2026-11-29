# 初期データ（何度実行しても重複しない）
#   bin/rails db:seed
#
# 管理者 admin@example / admin を作る（開発・本番共通）。
# サンプルデータは開発では常に、本番では SEED_SAMPLE_DATA=true のときだけ作る。

admin_email = "admin@example"
admin_password = "admin"

unless User.exists?(email: admin_email)
  # 以前の管理者（admin@example.com、または本番で ADMIN_EMAIL に設定した管理者）がいれば、
  # 新しいメールアドレスとパスワードに変更して引き継ぐ（会議の参加・TODO の担当もそのまま）
  old_emails = [ "admin@example.com", ENV["ADMIN_EMAIL"] ].compact_blank.map { |e| e.strip.downcase }
  previous = User.where(email: old_emails).where.not(password_digest: nil).first
  if previous
    previous.update!(email: admin_email, password: admin_password)
  else
    User.create!(name: "管理者", email: admin_email, password: admin_password)
  end
end
# 2回目以降のデプロイではパスワードを上書きしない（画面で変更したパスワードを保つ）

return if Rails.env.production? && ENV["SEED_SAMPLE_DATA"] != "true"

members = [
  [ "田中 美咲", "misaki.tanaka" ], [ "佐藤 健太", "kenta.sato" ], [ "鈴木 葵", "aoi.suzuki" ],
  [ "高橋 翔", "sho.takahashi" ], [ "伊藤 遥", "haruka.ito" ], [ "渡辺 蓮", "ren.watanabe" ],
  [ "山本 結衣", "yui.yamamoto" ], [ "中村 陽", "haru.nakamura" ]
].map do |name, local|
  User.find_or_create_by!(email: "#{local}@example.com") { |u| u.name = name }
end

return if Meeting.exists?

today = Date.current
meetings = [
  [ "プロダクト定例", "開発の進捗と、今週の優先事項を確認します。", today - 2, [ 0, 1, 2, 3, 4 ] ],
  [ "デザインレビュー", "新機能の体験と画面デザインをレビューします。", today - 5, [ 0, 2, 3 ] ],
  [ "チーム振り返り", "今月の学びを共有し、次の改善につなげます。", today - 6, [ 0, 1, 4 ] ]
].map do |title, description, held_on, member_indexes|
  meeting = Meeting.create!(title: title, description: description, held_on: held_on)
  member_indexes.each { |i| meeting.participations.create!(user: members[i]) }
  meeting
end

# [会議, 担当者, 内容, 期限(今日からの日数), 達成日(今日からの日数 / nil=未達成)]
[
  [ 0, 0, "ユーザーヒアリングの質問項目を整理する", 3, nil ],
  [ 0, 2, "ダッシュボードの初稿を作成する", 4, nil ],
  [ 0, 1, "APIのレスポンス仕様を確認する", 4, nil ],
  [ 0, 3, "次回リリースの対象範囲をまとめる", 7, nil ],
  [ 0, 4, "検証環境のチェックリストを更新する", 8, nil ],
  [ 0, 1, "リリースノートの下書きを作成する", -1, nil ],
  [ 0, 0, "ヒアリング候補者のリストを共有する", -2, -1 ],
  [ 0, 2, "現行画面の課題を洗い出す", -4, -4 ],
  [ 0, 1, "開発スケジュールを共有する", -5, -5 ],
  [ 1, 2, "デザイン案を3点に絞り込む", 5, nil ],
  [ 2, 0, "振り返りの議題を集める", 3, nil ]
].each do |m, u, title, due, done|
  meetings[m].todos.create!(
    user: members[u], title: title, due_on: today + due,
    completed_at: done && (today + done).in_time_zone.change(hour: 15)
  )
end
