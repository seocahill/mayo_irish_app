# Admins and editors: the whole recordings learners most often couldn't follow yet.
class HardRecordingsController < ApplicationController
  before_action :require_course_designer

  def show
    @rows = HardRecordings.new.rows
  end
end
