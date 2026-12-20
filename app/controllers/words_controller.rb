# The learner's own words: the ones they know and the ones on their way, lesson
# by lesson, so the "words known" number on Today can be checked. Read-only.
class WordsController < ApplicationController
  def show
    @words = LearnerWords.new(current_user)
  end
end
