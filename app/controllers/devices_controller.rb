# Your devices: every place the learner is signed in, so a lost phone or a
# shared computer left signed in can be signed out from here. Only the
# learner's own sign-ins are listed or ended; this device is ended with Sign out.
class DevicesController < ApplicationController
  def index
    @sessions = current_user.sessions.order(created_at: :desc)
  end

  def destroy
    device = other_sessions.find(params[:id])
    device.destroy!
    redirect_to devices_path, notice: t(".signed_out")
  end

  def destroy_others
    count = other_sessions.destroy_all.size
    redirect_to devices_path, notice: t(".signed_out", count: count)
  end

  private

  def other_sessions = current_user.sessions.where.not(id: Current.session.id)
end
