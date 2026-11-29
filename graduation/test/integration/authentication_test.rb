require "test_helper"

class AuthenticationTest < ActionDispatch::IntegrationTest
  # --- 未ログインの拒否 ---

  # 画面の表示（GET）はすべてログイン画面へリダイレクトする
  test "未ログインでは、どの画面も表示せずログイン画面へリダイレクトする" do
    meeting = meetings(:teirei)
    todo = todos(:teirei_tanaka_open)

    [
      root_path, meetings_path, new_meeting_path, meeting_path(meeting), edit_meeting_path(meeting),
      users_path, new_user_path, edit_user_path(users(:tanaka)),
      new_meeting_todo_path(meeting), edit_meeting_todo_path(meeting, todo),
      new_meeting_participation_path(meeting), edit_password_path
    ].each do |path|
      get path
      assert_requires_login
    end
  end

  # 登録・更新・削除・達成の切り替え（POST / PATCH / DELETE）は、データを一切変更せずに拒否する
  test "未ログインでは、登録・更新・削除・達成の切り替えをすべて拒否し、データを変更しない" do
    meeting = meetings(:teirei)
    todo = todos(:teirei_tanaka_open)
    participation = participations(:teirei_tanaka)

    requests = [
      [ :post,   meetings_path,                                     { meeting: { title: "x", held_on: "2026-12-01" } } ],
      [ :patch,  meeting_path(meeting),                             { meeting: { title: "書き換え" } } ],
      [ :delete, meeting_path(meeting),                             {} ],
      [ :post,   users_path,                                        { user: { name: "x", email: "x@example.com" } } ],
      [ :patch,  user_path(users(:tanaka)),                         { user: { name: "書き換え" } } ],
      [ :delete, user_path(users(:suzuki)),                         {} ],
      [ :post,   meeting_participations_path(meeting),              { participation: { user_id: users(:suzuki).id } } ],
      [ :delete, meeting_participation_path(meeting, participation), {} ],
      [ :post,   meeting_todos_path(meeting),                       { todo: { title: "x", user_id: users(:tanaka).id } } ],
      [ :patch,  meeting_todo_path(meeting, todo),                  { todo: { title: "書き換え" } } ],
      [ :delete, meeting_todo_path(meeting, todo),                  {} ],
      [ :patch,  toggle_meeting_todo_path(meeting, todo),           {} ],
      [ :patch,  password_path,                                     { current_password: "admin", password: "hacked", password_confirmation: "hacked" } ]
    ]

    snapshot = -> { [ Meeting.count, User.count, Participation.count, Todo.count, Meeting.maximum(:updated_at), User.maximum(:updated_at), Todo.maximum(:updated_at) ] }

    assert_no_changes snapshot do
      requests.each do |method, path, params|
        send(method, path, params: params)
        assert_requires_login
      end
    end
    assert_not todo.reload.completed?
  end

  test "ログアウトすると、以降の操作は拒否される" do
    sign_in_as users(:admin)
    get meetings_path
    assert_response :success

    delete session_path
    assert_redirected_to new_session_path
    assert_equal "ログアウトしました。", flash[:notice]

    get meetings_path
    assert_requires_login
  end

  # --- ログイン ---

  test "正しいメールアドレスとパスワードでログインできる（メールアドレスは大文字でも可）" do
    post session_path, params: { email: " ADMIN@Example.COM ", password: "admin" }

    assert_redirected_to root_path
    follow_redirect!
    assert_select "header span", "管理者"
  end

  test "パスワードが違うとログインできない" do
    post session_path, params: { email: "admin@example.com", password: "wrong" }

    assert_response :unprocessable_entity
    assert_select ".msg.alert", "メールアドレスまたはパスワードが正しくありません。"
    get meetings_path
    assert_requires_login
  end

  test "パスワード未設定のメンバーはログインできない" do
    post session_path, params: { email: users(:tanaka).email, password: "" }

    assert_response :unprocessable_entity
  end

  test "ログイン済みでログイン画面を開くと会議一覧へ移動する" do
    sign_in_as users(:admin)
    get new_session_path

    assert_redirected_to root_path
  end

  # --- パスワード変更 ---

  test "パスワードを変更すると、新しいパスワードでだけログインできる" do
    sign_in_as users(:admin)
    patch password_path, params: { current_password: "admin", password: "newpass", password_confirmation: "newpass" }
    assert_redirected_to root_path
    delete session_path

    post session_path, params: { email: "admin@example.com", password: "admin" }
    assert_response :unprocessable_entity
    sign_in_as users(:admin), password: "newpass"
  end

  test "現在のパスワードが違うと変更できない" do
    sign_in_as users(:admin)
    patch password_path, params: { current_password: "wrong", password: "newpass", password_confirmation: "newpass" }

    assert_response :unprocessable_entity
    assert_select ".msg.alert", "現在のパスワードが正しくありません。"
    assert users(:admin).reload.authenticate("admin")
  end

  test "新しいパスワードが確認用と一致しないと変更できない" do
    sign_in_as users(:admin)
    patch password_path, params: { current_password: "admin", password: "newpass", password_confirmation: "other" }

    assert_response :unprocessable_entity
    assert users(:admin).reload.authenticate("admin")
  end
end
