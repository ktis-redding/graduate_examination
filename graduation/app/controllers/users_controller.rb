# メンバー管理。各アクションは「権限確認・入力の受け取り・保存の呼び出し」だけを行う。
#   一覧の検索 → MemberSearch（app/queries）
class UsersController < ApplicationController
  before_action :set_user, only: %i[edit update destroy]
  before_action :forbid_deleting_self, only: :destroy

  def index
    @search = MemberSearch.new(params[:q])
  end

  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)
    if @user.save
      redirect_to users_path, notice: "#{@user.name}さんを追加しました。"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @user.update(user_params)
      redirect_to users_path, notice: "#{@user.name}さんの情報を更新しました。"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @user.destroy
      redirect_to users_path, notice: "#{@user.name}さんを削除しました。", status: :see_other
    else
      redirect_to users_path, alert: "「#{@user.name}」は参加中の会議があるため削除できません。", status: :see_other
    end
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  # 権限確認：ログイン中の自分自身は削除できない
  def forbid_deleting_self
    redirect_to users_path, alert: "ログイン中のユーザーは削除できません。", status: :see_other if @user == current_user
  end

  def user_params
    params.expect(user: %i[name email])
  end
end
