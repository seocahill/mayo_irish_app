# Admins and editors: the listening clips learners most often couldn't make out.
class HardClipsController < ApplicationController
  before_action :require_course_designer

  def show
    @rows = HardClips.new.rows
  end
end
