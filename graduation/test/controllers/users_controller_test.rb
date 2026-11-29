require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:admin)
  end

  # --- 登録 ---

  test "メンバーを登録する。メールアドレスは前後の空白を除いて小文字で保存する" do
    assert_difference "User.count", 1 do
      post users_path, params: { user: { name: "高橋 翔", email: "  Sho.Takahashi@Example.COM " } }
    end

    assert_redirected_to users_path
    assert_equal "高橋 翔さんを追加しました。", flash[:notice]
    user = User.find_by!(name: "高橋 翔")
    assert_equal "sho.takahashi@example.com", user.email
    assert_nil user.password_digest, "メンバーはパスワードなし（ログイン不可）で登録される"
  end

  test "名前・メールアドレスが空なら登録しない" do
    assert_no_difference "User.count" do
      post users_path, params: { user: { name: "", email: "" } }
    end

    assert_response :unprocessable_entity
    assert_select ".errs li", text: "名前を入力してください"
    assert_select ".errs li", text: "メールアドレスを入力してください"
  end

  test "メールアドレスの形式が正しくなければ登録しない" do
    assert_no_difference "User.count" do
      post users_path, params: { user: { name: "高橋 翔", email: "sho.takahashi" } }
    end
    assert_select ".errs li", text: "メールアドレスの形式が正しくありません"
  end

  test "登録済みのメールアドレスは大文字小文字が違っても登録しない" do
    assert_no_difference "User.count" do
      post users_path, params: { user: { name: "別人", email: "MISAKI.TANAKA@example.com" } }
    end
    assert_select ".errs li", text: "メールアドレスはすでに登録されています"
  end

  # --- 更新 ---

  test "メンバーの名前とメールアドレスを更新する" do
    user = users(:suzuki)
    patch user_path(user), params: { user: { name: "鈴木 あおい", email: "Aoi@Example.com" } }

    assert_redirected_to users_path
    user.reload
    assert_equal [ "鈴木 あおい", "aoi@example.com" ], [ user.name, user.email ]
  end

  test "パスワードは更新パラメータで変更できない" do
    user = users(:suzuki)
    patch user_path(user), params: { user: { name: user.name, password: "hacked" } }

    assert_nil user.reload.password_digest
  end

  # --- 削除 ---

  test "会議に参加していないメンバーは削除できる" do
    assert_difference "User.count", -1 do
      delete user_path(users(:suzuki))
    end
    assert_redirected_to users_path
    assert_equal "鈴木 葵さんを削除しました。", flash[:notice]
  end

  test "会議に参加中のメンバーは削除できない" do
    assert_no_difference "User.count" do
      delete user_path(users(:tanaka))
    end
    assert_redirected_to users_path
    assert_equal "「田中 美咲」は参加中の会議があるため削除できません。", flash[:alert]
  end

  test "ログイン中の自分自身は削除できない" do
    assert_no_difference "User.count" do
      delete user_path(users(:admin))
    end
    assert_equal "ログイン中のユーザーは削除できません。", flash[:alert]
  end

  # --- 一覧 ---

  test "名前・メールアドレスで検索できる" do
    get users_path(q: "kenta")

    assert_response :success
    assert_select "tbody tr", count: 1
    assert_select "tbody td b", text: "佐藤 健太"
  end
end
