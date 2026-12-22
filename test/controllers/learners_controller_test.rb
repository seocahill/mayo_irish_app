require "test_helper"

class LearnersControllerTest < ActionDispatch::IntegrationTest
  test "admins see who is waiting for approval and what learners have done" do
    sign_in_as(users(:admin))

    get learners_path

    assert_response :success
    assert_select "#pending-heading + ul", text: /one@example.com/
    assert_select "form[action=?]", learner_approval_path(users(:one))
    assert_select "a[href=?]", learner_path(users(:two)), text: /two@example.com/
  end

  test "an admin approves someone who signed up" do
    sign_in_as(users(:admin))

    post learner_approval_path(users(:one))

    assert_redirected_to learners_path
    assert users(:one).reload.approved?
  end

  test "a learner's page shows their weeks and the lessons they've started" do
    QuizQuestion.sync_for(lessons(:one))
    QuizReview.create!(user: users(:two), quiz_question: QuizQuestion.first, box: 2, due_at: 1.day.from_now)
    sign_in_as(users(:admin))

    get learner_path(users(:two))

    assert_response :success
    assert_select "h1", text: "two@example.com"
    assert_select "#weeks-heading + div tbody tr", 8
    assert_select "a[href=?]", lesson_path(lessons(:one))
  end

  test "each total on a learner's page names its figure before the number, for screen readers" do
    sign_in_as(users(:admin))

    get learner_path(users(:two))

    figures = css_select("dl > div")
    assert_equal 3, figures.size
    figures.each { |figure| assert_equal %w[dt dd], figure.element_children.map(&:name) }
    assert_select "dl > div > dt", "Words known"
    assert_select "dl > div > dd.stat-figure", 3
  end

  test "learners can't see the page or approve anyone" do
    sign_in_as(users(:two))

    get learners_path
    assert_redirected_to root_path

    get learner_path(users(:admin))
    assert_redirected_to root_path

    post learner_approval_path(users(:one))
    assert_redirected_to root_path
    assert_not users(:one).reload.approved?
  end

  test "admins find the page from the lessons list" do
    sign_in_as(users(:admin))

    get lessons_path

    assert_select "a[href=?]", learners_path
  end

  test "an admin makes a learner an editor and takes it back" do
    sign_in_as(users(:admin))

    get learner_path(users(:two))
    assert_select "form[action=?]", learner_editor_role_path(users(:two)), text: /Make editor/

    post learner_editor_role_path(users(:two))
    assert_redirected_to learner_path(users(:two))
    assert users(:two).reload.editor?

    get learner_path(users(:two))
    assert_select "form[action=?] input[name=_method][value=delete]", learner_editor_role_path(users(:two))

    delete learner_editor_role_path(users(:two))
    assert_redirected_to learner_path(users(:two))
    assert_not users(:two).reload.editor?
  end

  test "taking the editor role back revokes their chat app's tokens" do
    users(:two).update!(editor: true)
    app = Doorkeeper::Application.create!(name: "Chat app", redirect_uri: "https://claude.ai/api/mcp/auth_callback",
                                          scopes: "mcp:access", confidential: false)
    token = Doorkeeper::AccessToken.create!(resource_owner_id: users(:two).id, application: app,
                                            scopes: "mcp:access", expires_in: 2.hours, refresh_token: "r-#{SecureRandom.hex}")
    other = Doorkeeper::AccessToken.create!(resource_owner_id: users(:admin).id, application: app,
                                            scopes: "mcp:access", expires_in: 2.hours)
    sign_in_as(users(:admin))

    delete learner_editor_role_path(users(:two))

    assert token.reload.revoked?
    assert_not other.reload.revoked?
  end

  test "a learner still waiting for approval has no editor switch" do
    sign_in_as(users(:admin))

    get learner_path(users(:one))

    assert_select "#editor-heading", count: 0
  end

  test "an admin's own page has no editor switch" do
    sign_in_as(users(:admin))

    get learner_path(users(:admin))

    assert_select "#editor-heading", count: 0
  end

  test "learners and editors can't hand out the editor role" do
    users(:two).update!(editor: true)
    sign_in_as(users(:two))

    post learner_editor_role_path(users(:newcomer))
    assert_redirected_to root_path
    assert_not users(:newcomer).reload.editor?

    delete learner_editor_role_path(users(:two))
    assert_redirected_to root_path
    assert users(:two).reload.editor?
  end
end
