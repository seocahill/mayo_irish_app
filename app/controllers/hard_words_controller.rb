# Admins and editors: the words learners miss most in review.
class HardWordsController < ApplicationController
  before_action :require_course_designer

  def show
    @rows = HardWords.new.rows
  end
end
