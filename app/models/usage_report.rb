# Course-wide figures for the admin Usage page, from what learners already
# record, for approved learners (admins' own testing is left out). Nothing here
# is sent anywhere. Weeks start on Monday and run oldest first. Listening
# minutes come from the per-day listening log (ListeningDay). The habit
# figures (days practised, new learners back within a week) count practice the
# way Your weeks does (PracticeDays): an answer, listening, recording yourself,
# or a turn in a tutor chat or comhrá, by day in the app's time zone.
class UsageReport
  WEEKS = 12
  # A new learner counts as back if they practised again on another day within
  # this many days of their first.
  RETURN_DAYS = 7

  Week = Data.define(:starts_on, :active, :returning, :retention, :answers, :accuracy, :minutes_spoken, :lessons_started, :questions,
                     :days_practised, :minutes_listened, :new_learners, :new_back)
  Stage = Data.define(:lesson, :opened, :quizzed)

  def initialize(now: Time.current)
    @learners = User.where(approved: true, admin: false).select(:id)
    @first = (now.beginning_of_week - (WEEKS - 1).weeks)
  end

  def weeks
    @weeks ||= week_starts.each_with_index.map { |start, i| week(start, i) }
  end

  # For each curriculum lesson: how many learners opened it, and how many went on to answer its quiz.
  def stages
    opened = LessonVisit.where(user_id: @learners).group(:lesson_id).distinct.count(:user_id)
    quizzed = QuizReview.where(user_id: @learners).joins(:quiz_question).group("quiz_questions.lesson_id").distinct.count(:user_id)
    Lesson.curriculum.published.ordered.map do |lesson|
      Stage.new(lesson: lesson, opened: opened.fetch(lesson.id, 0), quizzed: quizzed.fetch(lesson.id, 0))
    end
  end

  private

  def week_starts = Array.new(WEEKS) { |i| @first + i.weeks }

  def week(start, i)
    key = bucket(start)
    active = learners_by_week.fetch(key, Set.new)
    before = i.zero? ? nil : learners_by_week.fetch(bucket(week_starts[i - 1]), Set.new)
    returning = before ? (active & before).size : nil
    right, total = answer_counts.fetch(key, [ 0, 0 ])
    Week.new(starts_on: start.to_date, active: active.size, returning: returning,
             retention: (before.present? ? (returning * 100.0 / before.size).round : nil),
             answers: total, accuracy: (total.positive? ? (right * 100.0 / total).round : nil),
             minutes_spoken: minutes(spoken_seconds[key]),
             lessons_started: lessons_started.fetch(key, 0), questions: questions.fetch(key, 0),
             days_practised: median(practice_days_by_week.fetch(key, {}).values.map(&:size)),
             minutes_listened: minutes(listening_seconds[key]),
             new_learners: new_by_week.fetch(key, []).size,
             new_back: new_by_week.fetch(key, []).count { |user| back_within_a_week?(user) })
  end

  def median(counts)
    return if counts.empty?

    sorted = counts.sort
    mid = sorted.size / 2
    return sorted[mid] if sorted.size.odd?

    half = (sorted[mid - 1] + sorted[mid]).fdiv(2)
    half == half.floor ? half.to_i : half
  end

  def listening_seconds
    @listening_seconds ||= ListeningDay.where(user_id: @learners, day: @first.to_date..).group(:day).sum(:seconds)
                                       .each_with_object(Hash.new(0)) { |(day, seconds), sums| sums[bucket(day)] += seconds }
  end

  # The days each learner practised from the first week shown onwards, as
  # user => Set of dates. A new learner's first day is always in that range.
  def practice_dates
    @practice_dates ||= begin
      dates = Hash.new { |h, k| h[k] = Set.new }
      from = @first.to_date
      ListeningDay.where(user_id: @learners, day: from.., seconds: 1..).pluck(:user_id, :day).each { |user, day| dates[user] << day }
      SpeakingDay.where(user_id: @learners, day: from.., seconds: 1..).pluck(:user_id, :day).each { |user, day| dates[user] << day }
      answer_logs.each { |user, at, _| dates[user] << at.in_time_zone.to_date }
      chat_turns.each { |user, at| dates[user] << at.in_time_zone.to_date }
      dates
    end
  end

  def chat_turns
    ChatMessage.where(role: "user").joins(:chat_session)
               .where(chat_sessions: { user_id: @learners }, created_at: @first..).pluck("chat_sessions.user_id", :created_at)
  end

  # week => { user => Set of the days they practised that week }
  def practice_days_by_week
    @practice_days_by_week ||= practice_dates.each_with_object(Hash.new { |h, k| h[k] = {} }) do |(user, dates), weeks|
      dates.group_by { |date| bucket(date) }.each { |week, days| weeks[week][user] = days }
    end
  end

  # Learners whose first ever practice day falls in each week shown, by week.
  def new_by_week
    @new_by_week ||= first_practice_days.select { |_, day| day >= @first.to_date }
                                        .group_by { |_, day| bucket(day) }.transform_values { |pairs| pairs.map(&:first) }
  end

  def back_within_a_week?(user)
    first = first_practice_days[user]
    practice_dates[user].any? { |date| date > first && date <= first + RETURN_DAYS }
  end

  # Each learner's first practice day ever (not only within the weeks shown),
  # so someone who practised before the window isn't counted as new.
  def first_practice_days
    @first_practice_days ||= begin
      firsts = [
        ReviewLog.where(user_id: @learners).group(:user_id).minimum(:answered_at).transform_values { |at| at.in_time_zone.to_date },
        ListeningDay.where(user_id: @learners, seconds: 1..).group(:user_id).minimum(:day),
        SpeakingDay.where(user_id: @learners, seconds: 1..).group(:user_id).minimum(:day),
        ChatMessage.where(role: "user").joins(:chat_session).where(chat_sessions: { user_id: @learners })
                   .group("chat_sessions.user_id").minimum(:created_at).transform_values { |at| at.in_time_zone.to_date }
      ]
      firsts.each_with_object({}) do |hash, all|
        hash.each { |user, day| all[user] = [ all[user], day ].compact.min }
      end
    end
  end

  def bucket(time) = time.to_date.beginning_of_week

  def minutes(seconds) = seconds.to_i.fdiv(60).round

  def answer_logs = @answer_logs ||= ReviewLog.where(user_id: @learners, answered_at: @first..).pluck(:user_id, :answered_at, :correct)

  def answer_counts
    @answer_counts ||= answer_logs.group_by { |_, at, _| bucket(at) }
                                  .transform_values { |logs| [ logs.count { |l| l[2] }, logs.size ] }
  end

  # Comhrá turns and days of recording yourself, as [user, when, seconds].
  def spoken_rows
    @spoken_rows ||= ChatMessage.where(role: "user").where.not(spoken_seconds: nil).joins(:chat_session)
                                .where(chat_sessions: { user_id: @learners }, created_at: @first..).pluck("chat_sessions.user_id", :created_at, :spoken_seconds) +
                     SpeakingDay.where(user_id: @learners, day: @first.to_date..).pluck(:user_id, :day, :seconds)
  end

  def spoken_seconds
    @spoken_seconds ||= spoken_rows.group_by { |_, at, _| bucket(at) }.transform_values { |r| r.sum { |_, _, s| s } }
  end

  def lessons_started
    @lessons_started ||= LessonVisit.where(user_id: @learners, created_at: @first..).pluck(:created_at)
                                    .group_by { |at| bucket(at) }.transform_values(&:size)
  end

  def questions
    @questions ||= NativeQuestion.where(user_id: @learners, created_at: @first..).pluck(:created_at)
                                 .group_by { |at| bucket(at) }.transform_values(&:size)
  end

  # Learners who did anything that counts as using the course, by week.
  def learners_by_week
    @learners_by_week ||= begin
      seen = Hash.new { |h, k| h[k] = Set.new }
      answer_logs.each { |user, at, _| seen[bucket(at)] << user }
      Listen.where(user_id: @learners, created_at: @first..).pluck(:user_id, :created_at).each { |user, at| seen[bucket(at)] << user }
      ListeningTime.where(user_id: @learners, updated_at: @first..).pluck(:user_id, :updated_at).each { |user, at| seen[bucket(at)] << user }
      ListeningDay.where(user_id: @learners, updated_at: @first..).pluck(:user_id, :updated_at).each { |user, at| seen[bucket(at)] << user }
      spoken_rows.each { |user, at, _| seen[bucket(at)] << user }
      LessonVisit.where(user_id: @learners, created_at: @first..).pluck(:user_id, :created_at).each { |user, at| seen[bucket(at)] << user }
      NativeQuestion.where(user_id: @learners, created_at: @first..).pluck(:user_id, :created_at).each { |user, at| seen[bucket(at)] << user }
      seen
    end
  end
end
