# The learner's own whole phrases: the ones they know and the ones on their
# way, lesson by lesson, so the "phrases known" line on Today can be checked,
# and how many come back for review on each of the next seven days. Read-only.
class PhrasesController < ApplicationController
  def show
    @phrases = LearnerPhrases.new(current_user)
    @forecast = QuizReview.phrase_forecast_for(current_user)
  end
end
