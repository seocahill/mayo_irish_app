# Admins and editors: the Irish words that appear more than once in the word lists.
class RepeatedWordsController < ApplicationController
  before_action :require_course_designer

  def show
    @report = RepeatedWords.new
  end
end
