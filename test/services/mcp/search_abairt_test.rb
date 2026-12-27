require "test_helper"

class Mcp::SearchAbairtTest < ActiveSupport::TestCase
  ABAIRT = %r{\Ahttps://abairt\.com/api/transcriptions}

  def stub_abairt(*entries)
    stub_request(:get, ABAIRT).to_return(status: 200, body: { entries: entries }.to_json)
  end

  def entry(id, irish, english: "a dog", speaker: "Máire", dialect: "acaill", status: nil)
    { id: id, word_or_phrase: irish, translation: english, audio_url: "https://clips.test/#{id}", status: status,
      speaker: { name: speaker, dialect: dialect } }.compact
  end

  def search(**args)
    response = with_abairt_token { Mcp::Tools::SearchAbairt.call(server_context: { user: users(:admin) }, **args) }
    [ response, (JSON.parse(response.content.first[:text]) unless response.error?) ]
  end

  test "lists Mayo speakers' entries exactly as Abairt gives them, confirmed first" do
    stub_abairt(entry(1, "Tá  an madra  amuigh", status: "unconfirmed"),
                entry(2, "Chonaic mé madra", english: nil, speaker: "Seán", dialect: nil),
                entry(3, "", speaker: "Nobody"))

    response, body = search(query: " madra ")

    assert_not response.error?
    assert_equal "madra", body["query"]
    assert_equal 2, body["total"]
    first, second = body["entries"]
    assert_equal({ "abairt_entry_id" => 2, "irish" => "Chonaic mé madra", "english" => nil,
                   "speaker" => { "name" => "Seán", "dialect" => nil }, "confirmed" => true,
                   "audio_url" => "https://clips.test/2" }, first)
    assert_equal "Tá an madra amuigh", second["irish"]
    assert_equal false, second["confirmed"]
    assert_equal({ "name" => "Máire", "dialect" => "acaill" }, second["speaker"])
    assert_requested :get, ABAIRT, query: hash_including("q" => "madra", "mayo" => "true", "has_audio" => "true")
  end

  test "limit caps the entries returned but total counts them all" do
    stub_abairt(*(1..5).map { |i| entry(i, "madra #{i}") })

    _, body = search(query: "madra", limit: 2)

    assert_equal 5, body["total"]
    assert_equal [ 1, 2 ], body["entries"].map { |e| e["abairt_entry_id"] }
  end

  test "a repeated search is answered from the cache" do
    stub_abairt(entry(1, "madra"))
    previous = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    2.times { search(query: "Madra") }
    assert_requested :get, ABAIRT, times: 1
  ensure
    Rails.cache = previous
  end

  test "says so when the query is too short or Abairt isn't connected" do
    response, = search(query: " m ")
    assert response.error?
    assert_match(/at least 2 letters/, response.content.first[:text])

    response = with_abairt_token(nil) { Mcp::Tools::SearchAbairt.call(query: "madra", server_context: {}) }
    assert response.error?
    assert_match(/isn't connected/, response.content.first[:text])
    assert_not_requested :get, ABAIRT
  end

  test "says so when Abairt's limit is used up or it can't be reached" do
    stub_request(:get, ABAIRT).to_return(status: 429)
    response, = search(query: "madra")
    assert response.error?
    assert_match(/hourly limit/, response.content.first[:text])

    stub_request(:get, ABAIRT).to_return(status: 500)
    response, = search(query: "madra")
    assert response.error?
    assert_match(/couldn't be searched/, response.content.first[:text])
  end
end
