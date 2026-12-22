module Oauth
  # Doorkeeper's consent screen, with one compatibility shim for the optional
  # `offline_access` scope (#446). ChatGPT asks for it to keep its refresh token;
  # clients registered before it existed only have `mcp:access`, and Doorkeeper
  # would refuse them with invalid_scope if they started asking for it after
  # reading the discovery documents. For those clients the scope is dropped from
  # the request instead. It grants nothing: refresh tokens are issued either way,
  # and the MCP endpoint only checks `mcp:access`. Stored applications are not
  # changed.
  class AuthorizationsController < Doorkeeper::AuthorizationsController
    OFFLINE_ACCESS = "offline_access".freeze

    private

    def pre_auth_params
      permitted = super
      requested = permitted[:scope].to_s.split
      if requested.include?(OFFLINE_ACCESS) && !client_has_offline_access?
        permitted[:scope] = (requested - [ OFFLINE_ACCESS ]).join(" ").presence
      end
      permitted
    end

    def client_has_offline_access?
      client = Doorkeeper::Application.by_uid(params[:client_id])
      client.nil? || client.scopes.exists?(OFFLINE_ACCESS)
    end
  end
end
