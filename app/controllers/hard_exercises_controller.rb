# Admins and editors: the exercises learners most often rate Again in review.
class HardExercisesController < ApplicationController
  before_action :require_course_designer

  def show
    @rows = HardExercises.new.rows
  end
end
