# 会議に紐づくコントローラ共通処理。存在しない会議IDは「会議が見つかりません」画面を表示する。
module MeetingScoped
  extend ActiveSupport::Concern

  included do
    rescue_from ActiveRecord::RecordNotFound, with: :render_meeting_not_found
  end

  private

  def set_meeting
    @meeting = Meeting.find(params[:meeting_id] || params[:id])
  end

  def render_meeting_not_found
    render "meetings/not_found", status: :not_found
  end
end
