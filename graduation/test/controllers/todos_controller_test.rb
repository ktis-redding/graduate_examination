require "test_helper"

class TodosControllerTest < ActionDispatch::IntegrationTest
  setup do
    @meeting = meetings(:teirei)
    @todo = todos(:teirei_tanaka_open)
    sign_in_as users(:admin)
  end

  # --- 登録 ---

  test "TODOを登録する（未達成として登録される）" do
    assert_difference -> { @meeting.todos.count }, 1 do
      post meeting_todos_path(@meeting),
           params: { todo: { title: "議事録を共有する", user_id: users(:sato).id, due_on: "2026-12-01" } }
    end

    assert_redirected_to meeting_path(@meeting)
    assert_equal "TODOを追加しました。", flash[:notice]
    todo = @meeting.todos.order(:id).last
    assert_equal [ "議事録を共有する", users(:sato), Date.new(2026, 12, 1) ], [ todo.title, todo.user, todo.due_on ]
    assert_not todo.completed?
  end

  test "期限は空でも登録できる" do
    assert_difference "Todo.count", 1 do
      post meeting_todos_path(@meeting), params: { todo: { title: "いつかやる", user_id: users(:sato).id, due_on: "" } }
    end
    assert_nil Todo.order(:id).last.due_on
  end

  test "内容が空なら登録しない" do
    assert_no_difference "Todo.count" do
      post meeting_todos_path(@meeting), params: { todo: { title: "", user_id: users(:sato).id } }
    end
    assert_response :unprocessable_entity
    assert_select ".errs li", text: "TODOの内容を入力してください"
  end

  test "会議の参加者でないメンバーを担当者にはできない" do
    assert_no_difference "Todo.count" do
      post meeting_todos_path(@meeting), params: { todo: { title: "資料作成", user_id: users(:suzuki).id } }
    end
    assert_response :unprocessable_entity
    assert_select ".errs li", text: "担当者はこの会議の参加者から選択してください"
  end

  test "参加者がいない会議では、TODO追加画面で参加者の追加を促す" do
    meeting = Meeting.create!(title: "新しい会議", held_on: Date.current)
    get new_meeting_todo_path(meeting)

    assert_response :success
    assert_select "p", text: "先に、参加者を追加してください。"
    assert_select "form", count: 1, message: "TODOのフォームは出さない（ヘッダーのログアウトボタンのみ）"
  end

  # --- 更新 ---

  test "TODOを更新する" do
    patch meeting_todo_path(@meeting, @todo), params: { todo: { title: "質問項目を確定する", user_id: users(:sato).id, due_on: "" } }

    assert_redirected_to meeting_path(@meeting)
    @todo.reload
    assert_equal [ "質問項目を確定する", users(:sato), nil ], [ @todo.title, @todo.user, @todo.due_on ]
  end

  test "不正な値では更新しない" do
    patch meeting_todo_path(@meeting, @todo), params: { todo: { title: "" } }

    assert_response :unprocessable_entity
    assert_equal "ユーザーヒアリングの質問項目を整理する", @todo.reload.title
  end

  # --- 削除 ---

  test "TODOを削除する" do
    assert_difference "Todo.count", -1 do
      delete meeting_todo_path(@meeting, @todo)
    end
    assert_redirected_to meeting_path(@meeting)
    assert_response :see_other
    assert_equal "TODOを削除しました。", flash[:notice]
  end

  test "別の会議のTODOは、この会議のURLからは操作できない（404）" do
    other = todos(:review_tanaka_open)

    assert_no_difference "Todo.count" do
      delete meeting_todo_path(@meeting, other)
    end
    assert_response :not_found

    patch toggle_meeting_todo_path(@meeting, other)
    assert_response :not_found
    assert_not other.reload.completed?
  end

  # --- 達成の切り替え ---

  test "未達成のTODOを達成にすると達成日時が入り、未達成タブに戻る" do
    freeze_time do
      patch toggle_meeting_todo_path(@meeting, @todo)

      assert_redirected_to meeting_path(@meeting, tab: "open")
      assert_equal "「#{@todo.title}」を達成にしました。", flash[:notice]
      assert_equal Time.current, @todo.reload.completed_at
    end
  end

  test "達成済みのTODOを未達成に戻すと達成日時が消え、達成タブに戻る" do
    todo = todos(:teirei_sato_done)
    patch toggle_meeting_todo_path(@meeting, todo)

    assert_redirected_to meeting_path(@meeting, tab: "done")
    assert_equal "「#{todo.title}」を未達成に戻しました。", flash[:notice]
    assert_nil todo.reload.completed_at
  end

  test "達成にすると会議の最終更新日時も更新される（会議一覧の並び順に反映）" do
    @meeting.update_column(:updated_at, 1.week.ago)

    assert_changes -> { @meeting.reload.updated_at } do
      patch toggle_meeting_todo_path(@meeting, @todo)
    end
  end
end
