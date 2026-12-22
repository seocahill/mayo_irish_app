module Oauth
  # Doorkeeper's token endpoint, with the refresh side of the offline_access
  # shim (#446, see Oauth::AuthorizationsController). Doorkeeper refuses a
  # refresh that asks for a scope the refresh token doesn't hold, so a token
  # issued without offline_access (every token from before this change, and
  # every token for a client registered before it) has the scope dropped from
  # the refresh request instead, as long as something else is still asked for.
  # Nothing stored is changed.
  class TokensController < Doorkeeper::TokensController
    before_action :drop_offline_access_the_token_lacks, only: :create

    private

    def drop_offline_access_the_token_lacks
      parameters = request.parameters
      return unless parameters["grant_type"] == "refresh_token"

      requested = parameters["scope"].to_s.split
      rest = requested - [ AuthorizationsController::OFFLINE_ACCESS ]
      return unless requested.include?(AuthorizationsController::OFFLINE_ACCESS) && rest.any?

      token = Doorkeeper::AccessToken.by_refresh_token(parameters["refresh_token"].to_s)
      return if token.nil? || token.scopes.exists?(AuthorizationsController::OFFLINE_ACCESS)

      parameters["scope"] = rest.join(" ")
    end
  end
end
