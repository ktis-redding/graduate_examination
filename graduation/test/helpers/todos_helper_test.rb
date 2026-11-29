require "test_helper"

class TodosHelperTest < ActionView::TestCase
  setup do
    travel_to Time.zone.local(2026, 11, 28, 10, 0)
  end

  test "期限内の未達成TODOは期限日だけを表示する" do
    todo = Todo.new(due_on: Date.new(2026, 11, 30))

    assert_dom_equal "<td>11月30日</td>", todo_date_cell(todo)
    assert_nil todo_row_class(todo)
  end

  test "期限切れは（期限超過）を付けて赤字、行に印を付ける" do
    todo = Todo.new(due_on: Date.new(2026, 11, 20))

    assert_dom_equal %(<td class="late">11月20日（期限超過）</td>), todo_date_cell(todo)
    assert_equal "od", todo_row_class(todo)
  end

  test "期限なしは —" do
    assert_dom_equal "<td>—</td>", todo_date_cell(Todo.new)
  end

  test "達成済みは達成日を表示し、期限切れの印は付けない" do
    todo = Todo.new(due_on: Date.new(2026, 11, 1), completed_at: Time.zone.local(2026, 11, 25, 15, 0))

    assert_dom_equal "<td>11月25日</td>", todo_date_cell(todo)
    assert_nil todo_row_class(todo)
  end

  test "切り替えボタンの文言" do
    assert_equal "達成にする", todo_toggle_label(Todo.new)
    assert_equal "未達成に戻す", todo_toggle_label(Todo.new(completed_at: Time.current))
  end

  test "タブごとの文言（不明なタブは未達成）" do
    assert_equal "期限", todo_tab_text("open", :date_column)
    assert_equal "達成日", todo_tab_text("done", :date_column)
    assert_equal "期限の近い順", todo_tab_text("bogus", :order)
  end
end
