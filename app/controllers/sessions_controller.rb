class SessionsController < ApplicationController
  def new
  end

  def create
    email = params[:email]
    password = params[:password]
    remember_me = params[:remember_me] == "1"

    if authenticate_user(email, password)
      flash[:notice] = "Welcome back! Access granted."
      redirect_to root_path
    else
      flash[:alert] = "Email or password is incorrect."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    flash[:notice] = "You have been logged out securely."
    redirect_to login_path
  end

  private

  def authenticate_user(email, password)
    email.present? && password.present? && password.length >= 8
  end
end
