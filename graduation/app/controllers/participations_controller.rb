# 会議の参加者。各アクションは「権限確認・入力の受け取り・保存の呼び出し」だけを行う。
#   参加者候補の取得 → ParticipantsQuery（app/queries）
class ParticipationsController < ApplicationController
  include MeetingScoped

  before_action :set_meeting
  before_action :set_candidates, only: %i[new create]

  def new
    @participation = @meeting.participations.build
  end

  def create
    @participation = @meeting.participations.build(participation_params)
    if @participation.save
      redirect_to @meeting, notice: "#{@participation.user.name}さんを参加者に追加しました。"
    else
      render :new, status: :unprocessable_entity
    end
  end

  # その会議での担当 TODO も DB の外部キー（ON DELETE CASCADE）で一緒に削除される
  def destroy
    participation = @meeting.participations.find(params[:id])
    participation.destroy!
    redirect_to @meeting, notice: "#{participation.user.name}さんを参加者から外しました。", status: :see_other
  end

  private

  def set_candidates
    @candidates = ParticipantsQuery.candidates(@meeting)
  end

  def participation_params
    params.fetch(:participation, {}).permit(:user_id)
  end
end
