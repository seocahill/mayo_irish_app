# Admin-only: the nouns whose gender learners most often get wrong in review.
class HardGendersController < ApplicationController
  before_action :require_admin

  def show
    @rows = HardGenders.new.rows
  end
end
