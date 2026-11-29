# TODO ボードの表示（判定は TodoRules に任せ、ここでは見た目だけを決める）
module TodosHelper
  TAB_TEXTS = {
    "open" => { order: "期限の近い順", date_column: "期限", empty: "未達成のTODOはありません。",
                hint: "達成したTODOは「達成」に切り替えて確認できます。" },
    "done" => { order: "達成日の新しい順", date_column: "達成日", empty: "達成したTODOはまだありません。",
                hint: "達成したTODOも、必要に応じて未達成に戻せます。" }
  }.freeze

  def todo_tab_text(tab, key)
    TAB_TEXTS.fetch(TodoRules.tab(tab)).fetch(key)
  end

  def todo_row_class(todo)
    "od" if TodoRules.overdue?(todo)
  end

  # 「期限 / 達成日」セル：達成日 → 期限（期限切れなら赤字で（期限超過））→ 期限なしは —
  def todo_date_cell(todo)
    if TodoRules.completed?(todo)
      tag.td(l(todo.completed_at.to_date, format: :short))
    elsif todo.due_on.nil?
      tag.td("—")
    elsif TodoRules.overdue?(todo)
      tag.td("#{l(todo.due_on, format: :short)}（期限超過）", class: "late")
    else
      tag.td(l(todo.due_on, format: :short))
    end
  end

  def todo_toggle_label(todo)
    TodoRules.completed?(todo) ? "未達成に戻す" : "達成にする"
  end
end
