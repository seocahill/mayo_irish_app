require "test_helper"

class McpControllerTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:admin)
    @application = Doorkeeper::Application.create!(
      name: "Test MCP Client",
      redirect_uri: "https://claude.ai/api/mcp/auth_callback",
      scopes: "mcp:access",
      confidential: false
    )
    @token = Doorkeeper::AccessToken.create!(
      resource_owner_id: @admin.id,
      application: @application,
      scopes: "mcp:access",
      expires_in: 2.hours
    )
  end

  def auth_headers
    { "Authorization" => "Bearer #{@token.token}", "Content-Type" => "application/json" }
  end

  test "rejects requests without a token" do
    post mcp_path, params: rpc("tools/list").to_json, headers: { "Content-Type" => "application/json" }
    assert_response :unauthorized
    assert_match "invalid_token", @response.body
    assert_match(/Bearer resource_metadata=/, @response.headers["WWW-Authenticate"])
  end

  test "rejects a token without the mcp:access scope" do
    other = Doorkeeper::AccessToken.create!(resource_owner_id: @admin.id, application: @application, scopes: "", expires_in: 2.hours)
    post mcp_path, params: rpc("tools/list").to_json,
         headers: { "Authorization" => "Bearer #{other.token}", "Content-Type" => "application/json" }
    assert_response :unauthorized
  end

  test "rejects a token whose owner is no longer an admin" do
    @admin.update!(admin: false)
    post mcp_path, params: rpc("tools/list").to_json, headers: auth_headers
    assert_response :unauthorized
    assert_match "invalid_token", @response.body
    assert_match(/Bearer resource_metadata=/, @response.headers["WWW-Authenticate"])
  end

  test "a non-admin's token cannot call tools" do
    @admin.update!(admin: false)
    assert_no_difference -> { CourseProposal.count } do
      post mcp_path, headers: auth_headers, params: rpc("tools/call", {
        name: "capture_idea", arguments: { text: "Should not be saved" }
      }).to_json
    end
    assert_response :unauthorized
  end

  test "rejects a token whose owner no longer exists" do
    # The foreign key normally stops this; the check is a second line of defence.
    ActiveRecord::Base.connection.disable_referential_integrity do
      @token.update_columns(resource_owner_id: User.maximum(:id).to_i + 1)
    end
    post mcp_path, params: rpc("tools/list").to_json, headers: auth_headers
    assert_response :unauthorized
    assert_match "invalid_token", @response.body
    assert_match(/Bearer resource_metadata=/, @response.headers["WWW-Authenticate"])
  end

  test "lists tools with a valid token" do
    post mcp_path, params: rpc("tools/list").to_json, headers: auth_headers
    assert_response :success
    body = JSON.parse(@response.body)
    names = body.dig("result", "tools").map { |t| t["name"] }
    assert_equal %w[add_proposal_evidence capture_idea comment_on_proposal course_gaps create_proposal create_record exercise_words fill_queue flagged_replies get_proposal get_record learner_questions list_ideas list_records mayo_forms recordings_to_review repeated_words respond review_queue search_abairt search_course update_record what_changed what_learners_cant_follow what_learners_miss where_is_taught], names.sort
  end

  test "capture_idea saves an idea through the endpoint" do
    assert_difference -> { CourseProposal.count }, 1 do
      post mcp_path, headers: auth_headers, params: rpc("tools/call", {
        name: "capture_idea", arguments: { text: "A lesson on turf cutting" }
      }).to_json
    end
    assert_response :success
    assert_equal "A lesson on turf cutting", CourseProposal.order(:id).last.raw_text
  end

  test "initialize sends the server instructions" do
    post mcp_path, headers: auth_headers, params: rpc("initialize", {
      protocolVersion: "2025-06-18", capabilities: {}, clientInfo: { name: "test", version: "1" }
    }).to_json
    assert_response :success
    assert_includes JSON.parse(@response.body).dig("result", "instructions"), "Never compose, correct or guess Irish"
  end

  test "create_proposal works through the endpoint with nested evidence" do
    assert_difference -> { CourseProposal.count } => 1, -> { ProposalEvidence.count } => 2 do
      post mcp_path, headers: auth_headers, params: rpc("tools/call", {
        name: "create_proposal",
        arguments: { kind: "gap", title: "Weather words", rationale: "Asked about three times",
                     evidence: [ { source: "learner_questions #4" }, { source: "Erris p. 12", quote: "Tá sé fliuch" } ] }
      }).to_json
    end
    assert_response :success
    assert_nil JSON.parse(@response.body).dig("result", "isError").presence
    assert_equal "designer", CourseProposal.last.origin
  end

  test "create_proposal through the endpoint rejects too much evidence and an out-of-range priority" do
    six = Array.new(6) { |i| { source: "s#{i}" } }
    assert_no_difference -> { CourseProposal.count } do
      [ { evidence: six }, { priority: 9 } ].each do |extra|
        post mcp_path, headers: auth_headers, params: rpc("tools/call", {
          name: "create_proposal", arguments: { kind: "gap", title: "x", rationale: "y" }.merge(extra)
        }).to_json
        body = JSON.parse(@response.body)
        assert(body["error"].present? || body.dig("result", "isError"), "expected #{extra.keys.first} to be rejected")
      end
    end
  end

  test "search_course works through the endpoint" do
    SearchIndex.rebuild!
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "search_course", arguments: { query: "madra" }
    }).to_json
    assert_response :success
    assert_includes @response.body, "madra"
    assert_includes @response.body, "truncated"
  end

  test "respond decides a proposal through the endpoint as the token's user" do
    prop = CourseProposal.create!(kind: "gap", title: "Weather")
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "respond", arguments: { id: prop.id, decision: "defer", note: "after Christmas" }
    }).to_json
    assert_response :success
    prop.reload
    assert_equal "deferred", prop.status
    assert_equal @admin.email_address.split("@").first, prop.decided_by
    assert_equal "after Christmas", prop.proposal_comments.sole.body
  end

  test "what_changed works through the endpoint and changes nothing" do
    prop = CourseProposal.capture("A turf lesson", origin: "x").tap(&:save!)
    assert_no_difference -> { CourseProposal.count + ProposalComment.count + ProposalEvidence.count } do
      post mcp_path, headers: auth_headers, params: rpc("tools/call", {
        name: "what_changed", arguments: {}
      }).to_json
    end
    assert_response :success
    assert_includes @response.body, "A turf lesson"
    assert_equal "captured", prop.reload.status
  end

  test "course_gaps works through the endpoint" do
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "course_gaps", arguments: { lesson: 1 }
    }).to_json
    assert_response :success
    assert_includes @response.body, "Lesson One"
    assert_includes @response.body, "words_missing"

    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "course_gaps", arguments: { lesson: "one" }
    }).to_json
    assert_includes @response.body, "Invalid arguments"
  end

  test "repeated_words works through the endpoint" do
    lessons(:one).vocabulary_items.create!(irish: "madra", english: "hound", position: 9)
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "repeated_words", arguments: { lesson: 1, same_meaning_only: false }
    }).to_json
    assert_response :success
    assert_includes @response.body, "same_meaning_count"
    assert_includes @response.body, "hound"

    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "repeated_words", arguments: { lesson: "one" }
    }).to_json
    assert_includes @response.body, "Invalid arguments"
  end

  test "what_learners_miss works through the endpoint" do
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "what_learners_miss", arguments: { kind: "phrases" }
    }).to_json
    assert_response :success
    assert_includes @response.body, "phrases_more"

    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "what_learners_miss", arguments: { kind: "noun_forms" }
    }).to_json
    assert_response :success
    assert_includes @response.body, "noun_forms_more"

    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "what_learners_miss", arguments: { kind: "exercises" }
    }).to_json
    assert_response :success
    assert_includes @response.body, "exercises_more"

    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "what_learners_miss", arguments: { kind: "everything" }
    }).to_json
    assert_includes @response.body, "Invalid arguments"
  end

  test "what_learners_cant_follow works through the endpoint" do
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "what_learners_cant_follow", arguments: { kind: "recordings" }
    }).to_json
    assert_response :success
    assert_includes @response.body, "recordings_more"

    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "what_learners_cant_follow", arguments: { kind: "words" }
    }).to_json
    assert_includes @response.body, "Invalid arguments"
  end

  test "recordings_to_review works through the endpoint" do
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "recordings_to_review", arguments: { lesson: 1, waiting_only: true }
    }).to_json
    assert_response :success
    assert_includes @response.body, "checked_waiting"

    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "recordings_to_review", arguments: {}
    }).to_json
    assert_includes @response.body, "Missing required arguments: lesson"
  end

  test "flagged_replies works through the endpoint" do
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "flagged_replies", arguments: { lesson: 1, limit: 5 }
    }).to_json
    assert_response :success
    assert_includes @response.body, "course_wide"
  end

  test "fill_queue works through the endpoint" do
    lesson = lessons(:one)
    lesson.update!(published: false)
    lesson.lesson_slots.create!(slot_type: "dialogue", spec: "A short dialogue at the shop")
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "fill_queue", arguments: { lesson: lesson.number }
    }).to_json
    assert_response :success
    assert_includes @response.body, "A short dialogue at the shop"
  end

  test "learner_questions works through the endpoint" do
    users(:two).native_questions.create!(abairt_question_id: 7, status: "answered", answer_audio_url: "https://abairt.test/a7")
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "learner_questions", arguments: { limit: 5 }
    }).to_json
    assert_response :success
    assert_includes @response.body, "https://abairt.test/a7"
    assert_includes @response.body, "answered"

    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "learner_questions", arguments: { without_idea: "yes" }
    }).to_json
    assert_includes @response.body, "Invalid arguments"
  end

  test "review_queue works through the endpoint" do
    CourseProposal.capture("A turf lesson", origin: "darren").tap(&:save!)
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "review_queue", arguments: { limit: 3 }
    }).to_json
    assert_response :success
    assert_includes @response.body, "A turf lesson"
    assert_includes @response.body, "open_in_all"
  end

  test "get_proposal and comment_on_proposal work through the endpoint" do
    prop = CourseProposal.capture("An idea", origin: "x").tap(&:save!)
    assert_difference -> { ProposalComment.count }, 1 do
      post mcp_path, headers: auth_headers, params: rpc("tools/call", {
        name: "comment_on_proposal", arguments: { id: prop.id, text: "Yes please" }
      }).to_json
    end
    assert_response :success
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "get_proposal", arguments: { id: prop.id }
    }).to_json
    assert_includes @response.body, "Yes please"
    assert_includes @response.body, "An idea"
  end

  test "create_record makes a lesson as an unpublished draft" do
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "create_record",
      arguments: { resource: "lessons", attributes: { title: "Wrestling", number: 9100, position: 9100, published: true } }
    }).to_json
    assert_response :success

    lesson = Lesson.find_by(number: 9100)
    assert_not_nil lesson
    assert_not lesson.published?, "connector-created lessons must be drafts even if published:true is passed"
  end

  test "tools advertise annotations so the connector can auto-approve edits" do
    post mcp_path, params: rpc("tools/list").to_json, headers: auth_headers
    assert_response :success
    tools = JSON.parse(@response.body).dig("result", "tools").index_by { |t| t["name"] }

    assert_equal false, tools.dig("update_record", "annotations", "destructiveHint")
    assert_equal false, tools.dig("update_record", "annotations", "readOnlyHint")
    assert_equal true,  tools.dig("update_record", "annotations", "idempotentHint")
    assert_equal false, tools.dig("create_record", "annotations", "destructiveHint")
    assert_equal true,  tools.dig("get_record", "annotations", "readOnlyHint")
    assert_equal true,  tools.dig("list_records", "annotations", "readOnlyHint")
  end

  test "update_record edits an existing record" do
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "update_record",
      arguments: { resource: "lessons", id: lessons(:one).id, attributes: { title: "Renamed" } }
    }).to_json
    assert_response :success

    assert_equal "Renamed", lessons(:one).reload.title
  end

  test "connector edits are attributed to the connected user in the lesson history" do
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "update_record",
      arguments: { resource: "lessons", id: lessons(:one).id, attributes: { title: "Renamed" } }
    }).to_json

    version = PaperTrail::Version.where(lesson_id: lessons(:one).id).order(:id).last
    assert_equal @admin.id.to_s, version.whodunnit
  end

  test "create_record accepts phonetic and notes on phrases" do
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "create_record",
      arguments: { resource: "phrases", attributes: {
        lesson_id: lessons(:one).id, irish: "bean a chaointe",
        english: "keening woman", phonetic: "b′an ə xiɴt′ə", notes: "§523"
      } }
    }).to_json
    assert_response :success

    phrase = Phrase.find_by(irish: "bean a chaointe")
    assert_not_nil phrase
    assert_equal "b′an ə xiɴt′ə", phrase.phonetic
    assert_equal "§523", phrase.notes
  end

  test "GET is not allowed even with a token" do
    get mcp_path, headers: auth_headers
    assert_response :method_not_allowed
  end

  test "an editor's token lists only the course-design tools" do
    use_editor_token

    post mcp_path, params: rpc("tools/list").to_json, headers: auth_headers
    assert_response :success
    names = JSON.parse(@response.body).dig("result", "tools").map { |t| t["name"] }
    assert_equal %w[add_proposal_evidence capture_idea comment_on_proposal course_gaps exercise_words fill_queue flagged_replies get_proposal learner_questions list_ideas mayo_forms recordings_to_review repeated_words respond review_queue search_abairt search_course what_changed what_learners_cant_follow what_learners_miss where_is_taught], names.sort
    assert_equal "Gaeilge Mhaigh Eo Course Design", Mcp::Server.build(users(:two)).title
  end

  test "an editor's token is refused the record tools and create_proposal" do
    use_editor_token
    lesson = lessons(:one)

    assert_no_difference -> { VocabularyItem.count } do
      post mcp_path, headers: auth_headers, params: rpc("tools/call", {
        name: "create_record", arguments: { resource: "vocabulary_items", attributes: { lesson_id: lesson.id, irish: "x", english: "y" } }
      }).to_json
    end
    assert_response :success
    body = JSON.parse(@response.body)
    assert(body["error"] || body.dig("result", "isError"), "expected create_record to be refused: #{body}")

    original = lesson.title
    post mcp_path, headers: auth_headers, params: rpc("tools/call", {
      name: "update_record", arguments: { resource: "lessons", id: lesson.id, attributes: { title: "Changed" } }
    }).to_json
    assert_equal original, lesson.reload.title

    %w[list_records get_record create_proposal].each do |tool|
      post mcp_path, headers: auth_headers, params: rpc("tools/call", { name: tool, arguments: {} }).to_json
      body = JSON.parse(@response.body)
      assert(body["error"] || body.dig("result", "isError"), "expected #{tool} to be refused: #{body}")
    end
  end

  test "an editor can search Abairt" do
    use_editor_token
    stub_request(:get, %r{\Ahttps://abairt\.com/api/transcriptions})
      .to_return(status: 200, body: { entries: [ { id: 4, word_or_phrase: "Tá an madra amuigh", audio_url: "https://clips.test/4" } ] }.to_json)

    with_abairt_token do
      post mcp_path, headers: auth_headers, params: rpc("tools/call", { name: "search_abairt", arguments: { query: "madra" } }).to_json
    end

    assert_response :success
    result = JSON.parse(@response.body)["result"]
    assert_not result["isError"]
    assert_equal [ "Tá an madra amuigh" ], JSON.parse(result["content"].first["text"])["entries"].map { |e| e["irish"] }
  end

  test "an editor can use a course-design tool" do
    use_editor_token

    assert_difference -> { CourseProposal.count }, 1 do
      post mcp_path, headers: auth_headers, params: rpc("tools/call", {
        name: "capture_idea", arguments: { text: "A lesson on the bog" }
      }).to_json
    end
    assert_response :success
  end

  test "an editor's token stops working once the role is taken back" do
    use_editor_token
    users(:two).update!(editor: false)

    post mcp_path, params: rpc("tools/list").to_json, headers: auth_headers
    assert_response :unauthorized
  end

  test "an editor who hasn't been let into the beta is refused" do
    use_editor_token
    users(:two).update!(approved: false)

    post mcp_path, params: rpc("tools/list").to_json, headers: auth_headers
    assert_response :unauthorized
  end

  test "a plain learner's token is refused" do
    @token.update!(resource_owner_id: users(:two).id)

    post mcp_path, params: rpc("tools/list").to_json, headers: auth_headers
    assert_response :unauthorized
  end

  private

  def use_editor_token
    users(:two).update!(editor: true)
    @token.update!(resource_owner_id: users(:two).id)
  end

  def rpc(method, params = {})
    { jsonrpc: "2.0", id: 1, method: method, params: params }
  end
end
