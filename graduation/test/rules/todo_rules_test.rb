require "test_helper"

class TodoRulesTest < ActiveSupport::TestCase
  TODAY = Date.new(2026, 11, 28)

  def todo(due_on: nil, completed_at: nil)
    Todo.new(due_on: due_on, completed_at: completed_at)
  end

  # --- 期限切れの判定 ---

  test "期限が昨日の未達成TODOは期限切れ" do
    assert TodoRules.overdue?(todo(due_on: TODAY - 1), today: TODAY)
  end

  test "期限が今日ならまだ期限切れではない" do
    assert_not TodoRules.overdue?(todo(due_on: TODAY), today: TODAY)
  end

  test "期限が明日以降・期限なしは期限切れではない" do
    assert_not TodoRules.overdue?(todo(due_on: TODAY + 1), today: TODAY)
    assert_not TodoRules.overdue?(todo(due_on: nil), today: TODAY)
  end

  test "達成済みなら期限を過ぎていても期限切れにしない" do
    assert_not TodoRules.overdue?(todo(due_on: TODAY - 10, completed_at: Time.current), today: TODAY)
  end

  test "今日は日本時間で判定する" do
    travel_to Time.utc(2026, 11, 27, 23, 0) do # 日本時間 11/28 08:00
      assert TodoRules.overdue?(todo(due_on: Date.new(2026, 11, 27)))
    end
  end

  # --- タブ ---

  test "タブは open / done 以外を未達成（open）として扱う" do
    assert_equal "open", TodoRules.tab("open")
    assert_equal "done", TodoRules.tab("done")
    assert_equal "open", TodoRules.tab(nil)
    assert_equal "open", TodoRules.tab("DONE; DROP TABLE todos")
  end

  # --- 並び順（実際に DB で並べて確認） ---

  test "未達成：期限の近い順、同じ期限は作成の古い順、期限なしは最後" do
    meeting = meetings(:review)
    user = users(:tanaka)
    Todo.where(meeting: meeting).delete_all
    no_due = meeting.todos.create!(title: "期限なし", user: user, due_on: nil, created_at: 3.days.ago)
    later  = meeting.todos.create!(title: "12/5", user: user, due_on: Date.new(2026, 12, 5))
    second = meeting.todos.create!(title: "11/30 後", user: user, due_on: Date.new(2026, 11, 30), created_at: 1.day.ago)
    first  = meeting.todos.create!(title: "11/30 先", user: user, due_on: Date.new(2026, 11, 30), created_at: 2.days.ago)

    assert_equal [ first, second, later, no_due ], meeting.todos.order(*TodoRules.order_for("open")).to_a
  end

  test "達成：達成日時の新しい順" do
    meeting = meetings(:review)
    user = users(:tanaka)
    Todo.where(meeting: meeting).delete_all
    old   = meeting.todos.create!(title: "古い", user: user, completed_at: 3.days.ago)
    newest = meeting.todos.create!(title: "最新", user: user, completed_at: 1.hour.ago)
    middle = meeting.todos.create!(title: "中間", user: user, completed_at: 1.day.ago)

    assert_equal [ newest, middle, old ], meeting.todos.order(*TodoRules.order_for("done")).to_a
  end
end
