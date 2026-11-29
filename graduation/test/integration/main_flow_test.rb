require "test_helper"

# 主要な流れ：ログイン → 会議作成 → 参加者追加 → TODO追加 → 達成
# 画面に表示されたリンク・フォームの送信先をたどって操作し、各画面の表示まで確認する。
class MainFlowTest < ActionDispatch::IntegrationTest
  test "ログインから会議作成・参加者追加・TODO追加・達成まで" do
    # 1. ログイン
    get root_path
    assert_redirected_to new_session_path
    follow_redirect!
    assert_select "h1", "管理者ログイン"

    post session_path, params: { email: "admin@example.com", password: "admin" }
    follow_redirect!
    assert_select "h1", "会議一覧"
    assert_select ".msg", "ログインしました。"

    # 2. 会議作成
    assert_select "a[href=?]", new_meeting_path, text: "＋ 会議を作成"
    get new_meeting_path
    assert_select "form[action=?]", meetings_path

    post meetings_path, params: { meeting: { title: "キックオフ", held_on: "2026-12-01", description: "新プロジェクトの開始" } }
    meeting = Meeting.find_by!(title: "キックオフ")
    assert_redirected_to meeting_path(meeting)
    follow_redirect!
    assert_select "h1", "キックオフ"
    assert_select ".msg", "会議を作成しました。"
    assert_select "tbody td", text: "未達成のTODOはありません。"

    # 参加者がいないうちは、TODO追加画面で参加者の追加を促される
    get new_meeting_todo_path(meeting)
    assert_select "p", text: "先に、参加者を追加してください。"

    # 3. 参加者追加
    get new_meeting_participation_path(meeting)
    assert_select "select option", text: "佐藤 健太"

    post meeting_participations_path(meeting), params: { participation: { user_id: users(:sato).id } }
    follow_redirect!
    assert_select ".msg", "佐藤 健太さんを参加者に追加しました。"
    assert_select "aside .pl li span", "佐藤 健太"

    # 4. TODO追加（担当者の選択肢は参加者だけ。先頭の空欄は required な select に Rails が付ける「未選択」）
    get new_meeting_todo_path(meeting)
    assert_equal [ "佐藤 健太" ], css_select("select option").map(&:text).reject(&:blank?)

    due_on = Date.current + 7
    post meeting_todos_path(meeting), params: { todo: { title: "要件定義書を作成する", user_id: users(:sato).id, due_on: due_on.to_s } }
    todo = meeting.todos.find_by!(title: "要件定義書を作成する")
    follow_redirect!
    assert_select ".msg", "TODOを追加しました。"
    assert_select "tbody tr", count: 1 do
      assert_select "td b", "要件定義書を作成する"
      assert_select "td small", "佐藤 健太"
      assert_select "td", text: "#{due_on.month}月#{due_on.day}日"
      assert_select "form[action=?] button", toggle_meeting_todo_path(meeting, todo), text: "達成にする"
    end

    # 5. 達成
    patch toggle_meeting_todo_path(meeting, todo)
    follow_redirect!
    assert_select ".msg", "「要件定義書を作成する」を達成にしました。"
    assert_select "tbody td", text: "未達成のTODOはありません。"
    assert todo.reload.completed?

    get meeting_path(meeting, tab: "done")
    assert_select "tbody tr", count: 1 do
      assert_select "td b", "要件定義書を作成する"
      assert_select "td", text: "#{Date.current.month}月#{Date.current.day}日" # 達成日 = 今日
      assert_select "button", text: "未達成に戻す"
    end

    # 会議一覧では、更新した会議が先頭に来る
    get meetings_path
    assert_equal "キックオフ", css_select("article.card h3").first.text
  end
end
