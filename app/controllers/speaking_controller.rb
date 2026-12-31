# The learner's own speaking: minutes spoken and the lesson chats they spoke
# in, so the speaking lines under "What you can do" on Today can be checked.
# Read-only.
class SpeakingController < ApplicationController
  def show
    @speaking = LearnerSpeaking.new(current_user)
  end
end
