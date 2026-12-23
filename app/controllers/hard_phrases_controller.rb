# Admins and editors: the phrases learners miss most in review, with their grammar rule.
class HardPhrasesController < ApplicationController
  before_action :require_course_designer

  def show
    @rows = HardPhrases.new.rows
  end
end
