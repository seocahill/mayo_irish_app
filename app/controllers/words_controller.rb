# The learner's own words: the ones they know and the ones on their way, lesson
# by lesson, so the "words known" number on Today can be checked, and how many
# come back for review on each of the next seven days. Read-only.
class WordsController < ApplicationController
  def show
    @words = LearnerWords.new(current_user)
    @forecast = QuizReview.word_forecast_for(current_user)
  end
end
