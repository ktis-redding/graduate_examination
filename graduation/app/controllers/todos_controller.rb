# TODO。各アクションは「権限確認・入力の受け取り・保存の呼び出し」だけを行う。
#   担当者の選択肢 → ParticipantsQuery（app/queries）
class TodosController < ApplicationController
  include MeetingScoped

  before_action :set_meeting
  before_action :set_participants, only: %i[new create edit update]
  before_action :set_todo, only: %i[edit update destroy toggle]

  def new
    @todo = @meeting.todos.build
  end

  def create
    @todo = @meeting.todos.build(todo_params)
    if @todo.save
      redirect_to @meeting, notice: "TODOを追加しました。"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @todo.update(todo_params)
      redirect_to @meeting, notice: "TODOを更新しました。"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @todo.destroy!
    redirect_to @meeting, notice: "TODOを削除しました。", status: :see_other
  end

  # 達成 ⇔ 未達成の切り替え。操作したタブ（切り替え前の状態）に戻る
  def toggle
    @todo.toggle_completion!
    if @todo.completed?
      redirect_to meeting_path(@meeting, tab: "open"), notice: "「#{@todo.title}」を達成にしました。", status: :see_other
    else
      redirect_to meeting_path(@meeting, tab: "done"), notice: "「#{@todo.title}」を未達成に戻しました。", status: :see_other
    end
  end

  private

  def set_participants
    @participants = ParticipantsQuery.participants(@meeting)
  end

  def set_todo
    @todo = @meeting.todos.find(params[:id])
  end

  def todo_params
    params.expect(todo: %i[title user_id due_on])
  end
end
