# Roughly how many minutes a learner has practised today (in the app's time
# zone), from what the app already keeps: listening (whole recordings, clips
# and lesson audio, per day), speaking (comhrá turns and recording yourself)
# and answers, each answer costed as DailyPath reckons a review card. Today
# uses it to say when the minutes the learner picked are done. It is a rough
# figure: a Say it card the learner also recorded on counts both ways.
class TodayMinutes
  def initialize(user, day: Time.zone.today)
    @user = user
    @day = day
  end

  # Whole minutes, rounded down, so "10 of your 10" only shows once it's true.
  def minutes = seconds / 60

  def seconds
    @seconds ||= listening_seconds + speaking_seconds + answers * DailyPath::REVIEW_SECONDS_PER_CARD
  end

  def done?(goal) = goal.present? && minutes >= goal

  private

  attr_reader :user, :day

  def times = day.in_time_zone.all_day

  # ListeningDay#seconds already includes its clip_seconds.
  def listening_seconds = user.listening_days.where(day: day).sum(:seconds)

  def speaking_seconds
    user.speaking_days.where(day: day).sum(:seconds) +
      ChatMessage.spoken_by(user).where(created_at: times).sum(:spoken_seconds)
  end

  def answers = user.review_logs.where(answered_at: times).count
end
