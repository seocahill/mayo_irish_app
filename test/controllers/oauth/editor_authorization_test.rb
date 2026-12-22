require "test_helper"

# Who may click "Authorize" for a chat-app connector (#445): admins and
# editors, not plain learners.
class Oauth::EditorAuthorizationTest < ActionDispatch::IntegrationTest
  setup do
    @application = Doorkeeper::Application.create!(
      name: "Test MCP Client", redirect_uri: "https://claude.ai/api/mcp/auth_callback",
      scopes: "mcp:access", confidential: false
    )
  end

  test "an editor sees the consent page" do
    users(:two).update!(editor: true)
    sign_in_as(users(:two))

    get authorize_path

    assert_response :success
  end

  test "an admin sees the consent page" do
    sign_in_as(users(:admin))

    get authorize_path

    assert_response :success
  end

  test "an editor who hasn't been let into the beta is sent to sign in" do
    users(:two).update!(editor: true, approved: false)
    sign_in_as(users(:two))

    get authorize_path

    assert_redirected_to new_session_path
  end

  test "a plain learner is sent to sign in" do
    sign_in_as(users(:two))

    get authorize_path

    assert_redirected_to new_session_path
  end

  private

  def authorize_path
    oauth_authorization_path(response_type: "code", client_id: @application.uid,
                             redirect_uri: @application.redirect_uri, scope: "mcp:access",
                             code_challenge: "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM",
                             code_challenge_method: "S256")
  end
end
