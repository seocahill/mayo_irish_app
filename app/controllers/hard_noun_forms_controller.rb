# Admin-only: the plurals and genitives learners most often can't produce in review.
class HardNounFormsController < ApplicationController
  before_action :require_admin

  def show
    @rows = HardNounForms.new.rows
  end
end
