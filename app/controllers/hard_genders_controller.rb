# Admins and editors: the nouns whose gender learners most often get wrong in review.
class HardGendersController < ApplicationController
  before_action :require_course_designer

  def show
    @rows = HardGenders.new.rows
  end
end
