class HomeController < ApplicationController
  allow_unauthenticated_access
  before_action :require_onboarding, if: :authenticated?

  def show
    return render :welcome unless authenticated?

    @whats_new = current_user.whats_new_unseen
    @daily_path = DailyPath.new(current_user)
    @back_after_break = @daily_path.back_after_break?
    @minutes = params.key?(:minutes) ? params[:minutes].to_s.to_i : current_user.daily_minutes
    @minutes = @minutes&.presence_in(DailyPath::TIME_CHOICES)
    @today_minutes = TodayMinutes.new(current_user)
    @forecast = QuizReview.forecast_for(current_user)
    @spoken_time = SpokenTime.new(current_user)
    @listening_minutes = ListeningTime.minutes_for(current_user)
    @listening_minutes_this_week = ListeningDay.minutes_this_week(current_user)
    week_logs = current_user.review_logs.where(answered_at: Time.current.beginning_of_week..)
    @answers_this_week = week_logs.count
    @correct_this_week = week_logs.where(correct: true).count
    @course_words = @daily_path.course_words
    @milestones = Milestones.new(current_user, known_words: @daily_path.known_words, listening_minutes: @listening_minutes,
                                                spoken_minutes: @spoken_time.minutes)
    @can_do = CanDo.new(@milestones.strands).lines
  end

  private

  def require_onboarding
    redirect_to new_onboarding_path unless current_user.onboarded?
  end
end
