require "test_helper"

class AbairtUsageControllerTest < ActionDispatch::IntegrationTest
  ABAIRT = %r{\Ahttps://abairt\.com/api/transcriptions}

  def stub_abairt(*entries)
    stub_request(:get, ABAIRT).to_return(status: 200, body: { entries: entries }.to_json)
  end

  def entry(id, irish, english: "a dog", speaker: "Máire", dialect: "acaill", status: nil, audio_url: "https://clips.test/#{id}")
    { id: id, word_or_phrase: irish, translation: english, audio_url: audio_url, status: status,
      speaker: { name: speaker, dialect: dialect } }.compact
  end

  test "course designers see Mayo speakers' entries exactly as Abairt gives them, confirmed first, with audio" do
    stub_abairt(entry(1, "Tá an madra amuigh", status: "unconfirmed"),
                entry(2, "Chonaic mé madra", english: nil, speaker: nil, dialect: nil))
    sign_in_as(users(:admin))

    with_abairt_token { get abairt_usage_path(q: " madra ") }

    assert_response :success
    assert_requested :get, ABAIRT, query: hash_including("q" => "madra", "mayo" => "true")
    assert_select "#abairt-usage-heading", text: "2 entries from Mayo speakers"
    assert_select "#abairt-usage-entries li:first-child#abairt-entry-2" do
      assert_select "span[lang=ga]", text: "Chonaic mé madra"
      assert_select "p", text: /Speaker not named/
      assert_select ".chip", count: 0
      assert_select "audio[src='https://clips.test/2'][preload=none][aria-label='Hear Speaker not named say “Chonaic mé madra”']"
    end
    assert_select "#abairt-entry-1" do
      assert_select "span[lang=ga]", text: "Tá an madra amuigh"
      assert_select "span", text: "· a dog"
      assert_select "p", text: /Máire · acaill/
      assert_select "p", text: /Abairt entry 1/
      assert_select ".chip", text: "Transcription not yet confirmed"
    end
    assert_select "#abairt-usage-more", count: 0
  end

  test "audio that isn't https isn't played, and a full page of entries says Abairt may have more" do
    stub_abairt(entry(1, "madra", audio_url: "javascript:alert(1)"), *(2..20).map { |i| entry(i, "madra #{i}") })
    sign_in_as(users(:admin))

    with_abairt_token { get abairt_usage_path(q: "madra") }

    assert_select "#abairt-entry-1 audio", count: 0
    assert_select "#abairt-entry-2 audio", count: 1
    assert_select "#abairt-usage-more", text: /first 20 entries/
  end

  test "says so when Abairt has nothing, and keeps the Irish as typed" do
    stub_abairt
    sign_in_as(users(:admin))

    with_abairt_token { get abairt_usage_path(q: "tAthair") }

    assert_select "#abairt-usage-heading", text: "No entries from Mayo speakers"
    assert_select "#abairt-usage-none span[lang=ga]", text: "tAthair"
    assert_requested :get, ABAIRT, query: hash_including("q" => "tAthair")
  end

  test "explains a query that is too short, Abairt not connected, or Abairt failing, without a search" do
    sign_in_as(users(:admin))

    with_abairt_token { get abairt_usage_path(q: "m") }
    assert_select "#abairt-usage-problem", text: /at least 2 letters/

    with_abairt_token(nil) { get abairt_usage_path(q: "madra") }
    assert_select "#abairt-usage-problem", text: /isn't connected/
    assert_not_requested :get, ABAIRT

    stub_request(:get, ABAIRT).to_return(status: 500)
    with_abairt_token { get abairt_usage_path(q: "madra") }
    assert_response :success
    assert_select "#abairt-usage-problem", text: /couldn't be searched just now/
  end

  test "says so when this person has used up their hourly searches, or Abairt's limit is used up" do
    sign_in_as(users(:admin))
    previous = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    Rails.cache.write([ "mcp-search-abairt-uses", users(:admin).id ], AbairtUsage::HOURLY_SEARCHES, raw: true)

    with_abairt_token { get abairt_usage_path(q: "madra") }
    assert_select "#abairt-usage-problem", text: /30 new Abairt searches this hour/
    assert_not_requested :get, ABAIRT

    Rails.cache.clear
    stub_request(:get, ABAIRT).to_return(status: 429)
    with_abairt_token { get abairt_usage_path(q: "madra") }
    assert_select "#abairt-usage-problem", text: /Abairt's hourly limit is used up/

    with_abairt_token { get abairt_usage_path(q: "a" * 101) }
    assert_select "#abairt-usage-problem", text: /too long/
  ensure
    Rails.cache = previous
  end

  test "with no query it shows only the search box" do
    sign_in_as(users(:admin))

    get abairt_usage_path

    assert_response :success
    assert_select "input[name=q][lang=ga]"
    assert_select "#abairt-usage-heading", count: 0
    assert_not_requested :get, ABAIRT
  end

  test "editors can search; learners and visitors cannot" do
    stub_abairt(entry(1, "madra"))
    users(:two).update!(editor: true)
    sign_in_as(users(:two))
    with_abairt_token { get abairt_usage_path(q: "madra") }
    assert_response :success
    assert_select "#abairt-entry-1"

    users(:two).update!(editor: false)
    with_abairt_token { get abairt_usage_path(q: "madra") }
    assert_redirected_to root_path
  end

  test "signed-out visitors are sent to sign in" do
    get abairt_usage_path(q: "madra")

    assert_response :redirect
    assert_not_requested :get, ABAIRT
  end
end
