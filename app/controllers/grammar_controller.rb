# The learner's own grammar: the lessons whose grammar the tutor saw them use
# in conversation, so the grammar line under "What you can do" on Today can be
# checked. Read-only.
class GrammarController < ApplicationController
  def show
    @grammar = LearnerGrammar.new(current_user)
  end
end
