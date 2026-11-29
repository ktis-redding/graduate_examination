require "test_helper"

class PasswordChangeTest < ActiveSupport::TestCase
  setup do
    @admin = users(:admin) # パスワード: admin
  end

  def change(**attrs)
    PasswordChange.new(user: @admin, **attrs)
  end

  test "正しい現在のパスワードと新しいパスワードで変更できる" do
    assert change(current_password: "admin", password: "newpass", password_confirmation: "newpass").save
    assert @admin.reload.authenticate("newpass")
  end

  test "現在のパスワードが違うと変更しない（エラーはこの1件だけ）" do
    form = change(current_password: "wrong", password: "", password_confirmation: "")

    assert_not form.save
    assert_equal [ "現在のパスワードが正しくありません。" ], form.errors.full_messages
    assert @admin.reload.authenticate("admin")
  end

  test "新しいパスワードが空なら変更しない" do
    form = change(current_password: "admin", password: "", password_confirmation: "")

    assert_not form.save
    assert_equal [ "新しいパスワードを入力してください。" ], form.errors.full_messages
  end

  test "User モデルの検証（文字数・確認用との一致）の結果を返す" do
    short = change(current_password: "admin", password: "abc", password_confirmation: "abc")
    assert_not short.save
    assert_match "パスワードは4文字以上で入力してください", short.errors.full_messages.first

    # 直前の失敗で、メモリ上のユーザーのパスワードが書き換わったままになっていないこと
    assert @admin.authenticate("admin")

    mismatch = change(current_password: "admin", password: "newpass", password_confirmation: "other")
    assert_not mismatch.save
    assert_match "一致しません", mismatch.errors.full_messages.first
    assert @admin.reload.authenticate("admin")
  end

  test "パスワード未設定のユーザーは変更できない" do
    form = PasswordChange.new(user: users(:tanaka), current_password: "", password: "newpass", password_confirmation: "newpass")

    assert_not form.save
    assert_nil users(:tanaka).reload.password_digest
  end
end
