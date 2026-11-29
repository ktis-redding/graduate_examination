require "test_helper"

# 一覧系ページの DB 問い合わせ回数のテスト（N+1 問題の検出）。
#   1. 問い合わせ回数が決めた上限どおりであること
#   2. データ（行）を増やしても問い合わせ回数が変わらないこと ＝ 行ごとに問い合わせていない
# 回数が変わったときは、失敗メッセージに実際の SQL が出る。
class QueryCountTest < ActionDispatch::IntegrationTest
  # 各ページで発行してよい SQL（どれも行数に関係なく1回）
  #   ログイン中ユーザー: SELECT users WHERE id = ?（全ページ共通）
  EXPECTED = {
    meetings: 2,          # ログイン中ユーザー / 会議一覧
    users: 2,             # ログイン中ユーザー / メンバー一覧
    users_search: 3,      # ＋ 登録メンバーの総数（COUNT）
    meeting_todos: 5      # ログイン中ユーザー / 会議 / 参加者 / 参加者のメンバー / TODO（担当者は参加者から割り当てるので0回）
  }.freeze

  setup do
    @meeting = meetings(:teirei)
    sign_in_as users(:admin)
  end

  test "会議一覧：会議の数に関係なく問い合わせは2回" do
    assert_constant_queries(EXPECTED[:meetings]) { get meetings_path }
  end

  test "会議一覧の検索：会議の数に関係なく問い合わせは2回" do
    assert_constant_queries(EXPECTED[:meetings]) { get meetings_path(q: "会議") }
  end

  test "メンバー管理：メンバーの数に関係なく問い合わせは2回" do
    assert_constant_queries(EXPECTED[:users]) { get users_path }
  end

  test "メンバー管理の検索：メンバーの数に関係なく問い合わせは3回（総数の COUNT を含む）" do
    assert_constant_queries(EXPECTED[:users_search]) { get users_path(q: "example") }
  end

  test "TODO画面（未達成）：TODO・参加者の数に関係なく問い合わせは5回" do
    assert_constant_queries(EXPECTED[:meeting_todos]) { get meeting_path(@meeting) }
  end

  test "TODO画面（達成）：TODO・参加者の数に関係なく問い合わせは5回" do
    assert_constant_queries(EXPECTED[:meeting_todos]) { get meeting_path(@meeting, tab: "done") }
  end

  test "TODO画面（担当者・内容で絞り込み）：問い合わせは5回" do
    tanaka_id = users(:tanaka).id # フィクスチャの読み込み自体が SQL になるので、計測の外で取得しておく
    assert_constant_queries(EXPECTED[:meeting_todos]) do
      get meeting_path(@meeting, user_id: tanaka_id, q: "の")
    end
  end

  test "TODO画面：担当者ごとにメンバーを問い合わせない（TODOの担当者は読み込み済みの参加者を使う）" do
    add_rows(10)
    sql = capture_sql { get meeting_path(@meeting) }

    member_queries = sql.grep(/\ASELECT "users"\.\* FROM "users"/)
    assert_equal 2, member_queries.size, "ログイン中ユーザーと参加者のメンバー以外に users を問い合わせている:\n#{member_queries.join("\n")}"
    assert_no_match(/SELECT 1 AS one|COUNT\(/, sql.join("\n"), "件数確認のための追加の問い合わせをしている")
  end

  private

  # 少ないデータと多いデータで同じページを開き、問い合わせ回数が expected のまま変わらないことを確認する
  def assert_constant_queries(expected, &request)
    before = capture_sql(&request)
    assert_response :success
    assert_equal expected, before.size, sql_message("データが少ないとき", before)

    add_rows(10)
    rows_shown = css_select("tbody tr, article.card").size
    after = capture_sql(&request)
    assert_response :success
    assert_operator css_select("tbody tr, article.card").size, :>=, rows_shown, "データを増やしても表示件数が増えていない（テストデータの作り方を確認）"
    assert_equal before.size, after.size, sql_message("データを10件ずつ増やしたとき（行ごとに問い合わせている）", after)
  end

  # 会議・メンバー・参加者・TODO（未達成・達成）を count 件ずつ増やす
  def add_rows(count)
    count.times do |i|
      user = User.create!(name: "追加メンバー#{i}", email: "added#{i}.#{SecureRandom.hex(3)}@example.com")
      Meeting.create!(title: "追加の会議#{i}", held_on: Date.current - i)
      @meeting.participations.create!(user: user)
      @meeting.todos.create!(title: "追加のTODO#{i}", user: user, due_on: Date.current + i)
      @meeting.todos.create!(title: "達成したTODO#{i}", user: user, completed_at: i.hours.ago)
    end
  end

  def sql_message(label, sql)
    "#{label}の問い合わせ回数が想定と違います（#{sql.size}回）:\n" + sql.each_with_index.map { |q, i| "  #{i + 1}. #{q[0, 160]}" }.join("\n")
  end
end
