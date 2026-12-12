# Admin-only: the phrases learners miss most in review, with their grammar rule.
class HardPhrasesController < ApplicationController
  before_action :require_admin

  def show
    @rows = HardPhrases.new.rows
  end
end
