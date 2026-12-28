# Which of the last 28 days a learner practised on (any answer, listening,
# recording yourself, or a turn in a tutor chat or comhrá), in the app's time
# zone, for the calendar on Your weeks. It shows days, never a run of them:
# there is no streak to keep or lose.
class PracticeDays
  DAYS = 28

  Day = Data.define(:date, :practised)

  def initialize(user, today: Time.zone.today)
    @user = user
    @today = today
  end

  def first_day = today - (DAYS - 1)

  def days = (first_day..today).map { |date| Day.new(date: date, practised: practised_dates.include?(date)) }

  def count = days.count(&:practised)

  # The days laid out Monday first, one row a week: nil fills the days before
  # the first one and after today.
  def weeks
    padded = Array.new(first_day.cwday - 1) + days
    padded += Array.new((7 - padded.size % 7) % 7)
    padded.each_slice(7).to_a
  end

  private

  attr_reader :user, :today

  def times = first_day.in_time_zone.beginning_of_day..today.in_time_zone.end_of_day

  def practised_dates
    @practised_dates ||= Set.new(
      user.listening_days.where(day: first_day..today, seconds: 1..).pluck(:day) +
      user.speaking_days.where(day: first_day..today, seconds: 1..).pluck(:day) +
      dates_of(user.review_logs.where(answered_at: times).pluck(:answered_at)) +
      dates_of(ChatMessage.where(role: "user").joins(:chat_session).merge(user.chat_sessions)
                          .where(created_at: times).pluck(:created_at))
    )
  end

  def dates_of(times) = times.map { |time| time.in_time_zone.to_date }
end
