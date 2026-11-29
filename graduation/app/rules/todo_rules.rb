# TODO の業務ルール（期限切れの判定・タブ・並び順）。
# 画面（TodosHelper）と DB 問い合わせ（TodoBoard）の両方がここを参照する。
# ブラウザ側の app/javascript/lib/todos.js も同じルールにしている（変更するときは両方そろえる）。
module TodoRules
  TABS = %w[open done].freeze # open = 未達成 / done = 達成

  module_function

  # 不明な値は未達成タブとして扱う
  def tab(value)
    TABS.include?(value.to_s) ? value.to_s : "open"
  end

  def completed?(todo)
    todo.completed_at.present?
  end

  # 未達成で、期限が今日より前なら期限切れ（今日が期限の日はまだ期限内）
  def overdue?(todo, today: Date.current)
    !completed?(todo) && todo.due_on.present? && todo.due_on < today
  end

  # タブごとの並び順（ORDER BY に渡す）
  #   未達成: 期限の近い順（期限なしは最後）→ 作成の古い順
  #   達成:   達成日時の新しい順
  # 同順位でも毎回同じ順に並ぶよう、最後に id を加える
  def order_for(tab)
    todos = Todo.arel_table
    if tab(tab) == "done"
      [ todos[:completed_at].desc, todos[:id].desc ]
    else
      [ todos[:due_on].asc.nulls_last, todos[:created_at].asc, todos[:id].asc ]
    end
  end
end
