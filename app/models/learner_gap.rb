# How long a learner was away before today: the days between their last
# practice before today (an answer, listening, speaking, or a turn in a tutor
# chat or comhrá) and today, in the app's time zone. Today greets a learner back after a break with this, and
# keeps the greeting for the rest of that day, however much they then do.
class LearnerGap
  BREAK_DAYS = 4

  def initialize(user, today: Time.zone.today)
    @user = user
    @today = today
  end

  # nil when there was no practice before today (a first day).
  def days
    return @days if defined?(@days)

    @days = last_active_before_today&.then { |day| (today - day).to_i }
  end

  def back_after_break? = days.to_i >= BREAK_DAYS

  private

  attr_reader :user, :today

  def last_active_before_today
    [
      user.review_logs.where(answered_at: ...today.in_time_zone.beginning_of_day).maximum(:answered_at)&.in_time_zone&.to_date,
      user.listening_days.where(day: ...today).maximum(:day),
      user.speaking_days.where(day: ...today).maximum(:day),
      ChatMessage.where(role: "user").joins(:chat_session).merge(user.chat_sessions)
                 .where(created_at: ...today.in_time_zone.beginning_of_day).maximum(:created_at)&.in_time_zone&.to_date
    ].compact.max
  end
end
