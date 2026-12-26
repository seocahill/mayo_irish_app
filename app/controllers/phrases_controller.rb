# The learner's own whole phrases: the ones they know and the ones on their
# way, lesson by lesson, so the "phrases known" line on Today can be checked.
# Read-only.
class PhrasesController < ApplicationController
  def show
    @phrases = LearnerPhrases.new(current_user)
  end
end
