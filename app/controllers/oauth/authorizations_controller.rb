module Oauth
  # Doorkeeper's consent screen, with one compatibility shim for the optional
  # `offline_access` scope (#446). ChatGPT asks for it to keep its refresh token;
  # clients registered before it existed only have `mcp:access`, and Doorkeeper
  # would refuse them with invalid_scope if they started asking for it after
  # reading the discovery documents. For those clients the scope is dropped from
  # the request instead, as long as something else is still asked for (a request
  # for offline_access alone is left for Doorkeeper to refuse). It grants
  # nothing: refresh tokens are issued either way, and the MCP endpoint only
  # checks `mcp:access`. Stored applications are not changed.
  # Oauth::TokensController does the same for refresh requests.
  class AuthorizationsController < Doorkeeper::AuthorizationsController
    OFFLINE_ACCESS = "offline_access".freeze

    private

    def pre_auth_params
      permitted = super
      requested = permitted[:scope].to_s.split
      rest = requested - [ OFFLINE_ACCESS ]
      if requested.include?(OFFLINE_ACCESS) && rest.any? && !client_has_offline_access?(permitted[:client_id])
        permitted[:scope] = rest.join(" ")
      end
      permitted
    end

    def client_has_offline_access?(client_id)
      client = Doorkeeper::Application.by_uid(client_id) if client_id.present?
      client.nil? || client.scopes.exists?(OFFLINE_ACCESS)
    end
  end
end
