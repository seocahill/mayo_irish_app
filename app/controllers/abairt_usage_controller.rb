# Admins and editors: how Mayo speakers really say a word, from Abairt, with
# audio (#506). The web twin of the search_abairt connector tool; read-only.
class AbairtUsageController < ApplicationController
  before_action :require_course_designer

  def show
    @query = params[:q].to_s.strip
    @result = AbairtUsage.search(@query, user: current_user) if @query.present?
  end
end
