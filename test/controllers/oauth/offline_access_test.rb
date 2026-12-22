require "test_helper"

# ChatGPT asks for offline_access so it keeps its refresh token (#446).
class Oauth::OfflineAccessTest < ActionDispatch::IntegrationTest
  VERIFIER = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk".freeze
  CHALLENGE = "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM".freeze
  REDIRECT = "https://chatgpt.com/connector_platform_oauth_redirect".freeze

  test "both discovery documents list offline_access" do
    get "/.well-known/oauth-authorization-server"
    assert_equal %w[mcp:access offline_access], JSON.parse(@response.body)["scopes_supported"]

    get "/.well-known/oauth-protected-resource"
    assert_equal %w[mcp:access offline_access], JSON.parse(@response.body)["scopes_supported"]
  end

  test "a client that registers and asks for offline_access gets an access token and a refresh token" do
    post "/oauth/register", as: :json, params: { client_name: "ChatGPT", redirect_uris: [ REDIRECT ],
                                                 scope: "mcp:access offline_access" }
    assert_response :created
    client_id = JSON.parse(@response.body)["client_id"]
    assert_equal "mcp:access offline_access", JSON.parse(@response.body)["scope"]

    tokens = authorize_and_exchange(client_id, "mcp:access offline_access")

    assert tokens["access_token"].present?
    assert tokens["refresh_token"].present?
    assert_equal "mcp:access offline_access", tokens["scope"]

    post mcp_path, params: { jsonrpc: "2.0", id: 1, method: "tools/list" }.to_json,
                   headers: { "Authorization" => "Bearer #{tokens["access_token"]}", "Content-Type" => "application/json" }
    assert_response :success

    post oauth_token_path, params: { grant_type: "refresh_token", refresh_token: tokens["refresh_token"], client_id: client_id }
    assert_response :success
    assert JSON.parse(@response.body)["access_token"].present?
  end

  test "a client registered before offline_access existed still signs in when it asks for it" do
    app = Doorkeeper::Application.create!(name: "Claude", redirect_uri: REDIRECT, scopes: "mcp:access", confidential: false)

    tokens = authorize_and_exchange(app.uid, "mcp:access offline_access")

    assert_equal "mcp:access", tokens["scope"]
    assert tokens["refresh_token"].present?
    assert_equal "mcp:access", app.reload.scopes.to_s, "the stored application is not changed"
  end

  test "an old client's refresh that asks for offline_access still works" do
    app = Doorkeeper::Application.create!(name: "Claude", redirect_uri: REDIRECT, scopes: "mcp:access", confidential: false)
    tokens = authorize_and_exchange(app.uid, "mcp:access offline_access")

    post oauth_token_path, params: { grant_type: "refresh_token", refresh_token: tokens["refresh_token"],
                                     client_id: app.uid, scope: "mcp:access offline_access" }

    assert_response :success
    assert_equal "mcp:access", JSON.parse(@response.body)["scope"]
  end

  test "a new client's refresh keeps offline_access, and can't add a scope it never had" do
    post "/oauth/register", as: :json, params: { client_name: "ChatGPT", redirect_uris: [ REDIRECT ] }
    client_id = JSON.parse(@response.body)["client_id"]
    tokens = authorize_and_exchange(client_id, "mcp:access offline_access")

    post oauth_token_path, params: { grant_type: "refresh_token", refresh_token: tokens["refresh_token"],
                                     client_id: client_id, scope: "mcp:access offline_access" }
    assert_response :success
    refreshed = JSON.parse(@response.body)
    assert_equal "mcp:access offline_access", refreshed["scope"]

    post oauth_token_path, params: { grant_type: "refresh_token", refresh_token: refreshed["refresh_token"],
                                     client_id: client_id, scope: "mcp:access admin" }
    assert_response :bad_request
    assert_equal "invalid_scope", JSON.parse(@response.body)["error"]
  end

  test "an old client asking for offline_access alone is refused, not given mcp:access" do
    app = Doorkeeper::Application.create!(name: "Claude", redirect_uri: REDIRECT, scopes: "mcp:access", confidential: false)
    sign_in_as(users(:admin))

    get oauth_authorization_path(authorize_params(app.uid, "offline_access"))

    assert_no_match(/code=/, @response.location.to_s)
    assert_match(/invalid_scope|scope is invalid/, @response.location.to_s + @response.body)
  end

  test "the consent page lets the form post to the client's https redirect" do
    app = Doorkeeper::Application.create!(name: "ChatGPT", redirect_uri: REDIRECT, scopes: "mcp:access offline_access", confidential: false)
    sign_in_as(users(:admin))

    get oauth_authorization_path(authorize_params(app.uid, "mcp:access offline_access"))

    assert_response :success
    assert_match(/form-action 'self' https:/, response.headers["Content-Security-Policy-Report-Only"] || response.headers["Content-Security-Policy"])
  end

  test "denying on the consent page sends the person back with access_denied" do
    app = Doorkeeper::Application.create!(name: "ChatGPT", redirect_uri: REDIRECT, scopes: "mcp:access offline_access", confidential: false)
    sign_in_as(users(:admin))

    delete oauth_authorization_path, params: authorize_params(app.uid, "mcp:access offline_access")

    assert_response :redirect
    assert_match(/error=access_denied/, @response.location)
    assert_match(/state=xyz/, @response.location)
    assert_equal 0, Doorkeeper::AccessGrant.where(application: app).count
  end

  test "claude.ai's current flow, with no scope asked for, is unchanged" do
    app = Doorkeeper::Application.create!(name: "Claude", redirect_uri: REDIRECT, scopes: "mcp:access", confidential: false)

    tokens = authorize_and_exchange(app.uid, nil)

    assert_equal "mcp:access", tokens["scope"]
    assert tokens["refresh_token"].present?
  end

  test "a token with only offline_access is refused by /mcp" do
    app = Doorkeeper::Application.create!(name: "ChatGPT", redirect_uri: REDIRECT, scopes: "mcp:access offline_access", confidential: false)
    token = Doorkeeper::AccessToken.create!(resource_owner_id: users(:admin).id, application: app,
                                            scopes: "offline_access", expires_in: 2.hours)

    post mcp_path, params: { jsonrpc: "2.0", id: 1, method: "tools/list" }.to_json,
                   headers: { "Authorization" => "Bearer #{token.token}", "Content-Type" => "application/json" }
    assert_response :unauthorized
  end

  test "a scope nobody configured is still refused" do
    app = Doorkeeper::Application.create!(name: "ChatGPT", redirect_uri: REDIRECT, scopes: "mcp:access offline_access", confidential: false)
    sign_in_as(users(:admin))

    get oauth_authorization_path(authorize_params(app.uid, "mcp:access admin"))

    assert_no_match(/code=/, @response.location.to_s)
    assert_match(/invalid_scope|scope is invalid/, @response.location.to_s + @response.body)
  end

  private

  def authorize_params(client_id, scope)
    { response_type: "code", client_id: client_id, redirect_uri: REDIRECT, state: "xyz",
      code_challenge: CHALLENGE, code_challenge_method: "S256", scope: scope }.compact
  end

  def authorize_and_exchange(client_id, scope)
    sign_in_as(users(:admin))
    get oauth_authorization_path(authorize_params(client_id, scope))
    assert_response :success, "expected the consent page, got #{@response.status} #{@response.location}"

    post oauth_authorization_path, params: authorize_params(client_id, scope)
    assert_response :redirect
    code = Rack::Utils.parse_query(URI(@response.location).query)["code"]
    assert code.present?, "expected a code in #{@response.location}"

    post oauth_token_path, params: { grant_type: "authorization_code", code: code, client_id: client_id,
                                     redirect_uri: REDIRECT, code_verifier: VERIFIER }
    assert_response :success
    JSON.parse(@response.body)
  end
end
