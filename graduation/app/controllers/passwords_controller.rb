# パスワード変更。検証は PasswordChange（app/forms）が行う
class PasswordsController < ApplicationController
  def edit
  end

  def update
    @password_change = PasswordChange.new(user: current_user, **password_params)
    if @password_change.save
      redirect_to root_path, notice: "パスワードを変更しました。"
    else
      flash.now[:alert] = @password_change.errors.full_messages.join(" / ")
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def password_params
    params.permit(:current_password, :password, :password_confirmation).to_h.symbolize_keys
  end
end
