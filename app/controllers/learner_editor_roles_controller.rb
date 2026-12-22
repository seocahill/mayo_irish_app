# An admin making someone an editor (a course designer), or taking it back.
# Editors' chat-app connector reaches the course-design tools only, never the
# generic record tools (#445). Taking the role back cuts the connector off on
# its next call, because McpController checks the person's current role, and
# revokes their connector's tokens so ticking it again later needs a fresh
# sign-in from the chat app.
class LearnerEditorRolesController < ApplicationController
  before_action :require_admin
  before_action :set_learner

  def create
    @learner.update!(editor: true)
    redirect_to learner_path(@learner), notice: t(".made_editor", email: @learner.email_address)
  end

  def destroy
    User.transaction do
      @learner.update!(editor: false)
      revoke_connector_tokens
    end
    redirect_to learner_path(@learner), notice: t(".no_longer_editor", email: @learner.email_address)
  end

  private

  def set_learner
    @learner = User.find(params[:learner_id])
  end

  def revoke_connector_tokens
    Doorkeeper::AccessToken.where(resource_owner_id: @learner.id, revoked_at: nil).find_each(&:revoke)
  end
end
