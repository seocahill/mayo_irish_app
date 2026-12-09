# Your devices: every place the learner is signed in, so a lost phone or a
# shared computer left signed in can be signed out from here. Only the
# learner's own sign-ins are listed or ended; this device is ended with Sign out.
class DevicesController < ApplicationController
  def index
    # This device first, then the others, newest sign-in first.
    @sessions = current_user.sessions.order(created_at: :desc).partition { |s| s == Current.session }.flatten
  end

  def destroy
    device = other_sessions.find(params[:id])
    device.destroy!
    redirect_to devices_path, notice: t(".signed_out"), status: :see_other
  end

  def destroy_others
    count = other_sessions.destroy_all.size
    redirect_to devices_path, notice: t(".signed_out", count: count), status: :see_other
  end

  private

  def other_sessions = current_user.sessions.where.not(id: Current.session.id)
end
