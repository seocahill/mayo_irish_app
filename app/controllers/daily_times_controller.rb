# "Time today?" on Today: the learner's choice is kept on their account, so the
# daily path is sized the same way on their next visit. Anything that isn't one
# of the offered sizes (including "all") clears it, showing everything again.
class DailyTimesController < ApplicationController
  def update
    current_user.update!(daily_minutes: params[:minutes].to_s.to_i.presence_in(DailyPath::TIME_CHOICES))
    redirect_to root_path
  end
end
