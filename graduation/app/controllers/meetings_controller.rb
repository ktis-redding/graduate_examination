# 会議。各アクションは「権限確認（ログイン：ApplicationController）・入力の受け取り・保存の呼び出し」だけを行う。
#   一覧の検索 → MeetingSearch / 会議画面のデータ → TodoBoard（app/queries）
class MeetingsController < ApplicationController
  include MeetingScoped

  before_action :set_meeting, only: %i[show edit update destroy]

  def index
    @search = MeetingSearch.new(params[:q])
    return unless @search.missing_id?

    @missing_id = @search.query
    render :not_found, status: :not_found
  end

  def show
    @board = TodoBoard.new(@meeting, tab: params[:tab], query: params[:q], user_id: params[:user_id])
  end

  def new
    @meeting = Meeting.new(held_on: Date.current)
  end

  def create
    @meeting = Meeting.new(meeting_params)
    if @meeting.save
      redirect_to @meeting, notice: "会議を作成しました。"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @meeting.update(meeting_params)
      redirect_to @meeting, notice: "会議を更新しました。"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @meeting.destroy!
    redirect_to meetings_path, notice: "会議「#{@meeting.title}」を削除しました。", status: :see_other
  end

  private

  def meeting_params
    params.expect(meeting: %i[title description held_on])
  end
end
