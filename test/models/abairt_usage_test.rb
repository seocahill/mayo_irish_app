require "test_helper"

class AbairtUsageTest < ActiveSupport::TestCase
  ABAIRT = %r{\Ahttps://abairt\.com/api/transcriptions}

  def with_memory_cache
    previous = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    yield
  ensure
    Rails.cache = previous
  end

  test "entries keep Abairt's Irish, confirmed first, and only https audio is playable" do
    stub_request(:get, ABAIRT).to_return(status: 200, body: { entries: [
      { id: 1, word_or_phrase: "madra  mór", status: "unconfirmed", audio_url: "https://clips.test/1" },
      { id: 2, word_or_phrase: "an madra", audio_url: "http://clips.test/2" }
    ] }.to_json)

    result = with_abairt_token { AbairtUsage.search("madra", user: users(:admin)) }

    assert result.ok?
    assert_equal [ 2, 1 ], result.entries.map(&:abairt_entry_id)
    assert_equal "madra mór", result.entries.last.irish
    assert result.entries.last.playable?
    assert_not result.entries.first.playable?
    assert_not result.truncated
  end

  test "the page and the connector share one hourly limit per person" do
    with_memory_cache do
      stub_request(:get, ABAIRT).to_return(status: 200, body: { entries: [] }.to_json)
      with_abairt_token do
        AbairtUsage::HOURLY_SEARCHES.times { |i| assert AbairtUsage.search("madra#{i}", user: users(:admin)).ok? }

        assert_equal :hourly_limit, AbairtUsage.search("another", user: users(:admin)).error
        assert Mcp::Tools::SearchAbairt.call(query: "another", server_context: { user: users(:admin) }).error?
        assert AbairtUsage.search("madra0", user: users(:admin)).ok?, "a cached repeat doesn't count"
        assert AbairtUsage.search("another", user: users(:two)).ok?
      end
    end
  end

  test "failures say why and carry no entries" do
    assert_equal :too_short, AbairtUsage.search(" m ", user: nil).error
    assert_equal :too_long, AbairtUsage.search("a" * 101, user: nil).error
    assert_equal :not_configured, with_abairt_token(nil) { AbairtUsage.search("madra", user: nil) }.error

    stub_request(:get, ABAIRT).to_return(status: 429)
    assert_equal :rate_limited, with_abairt_token { AbairtUsage.search("madra", user: nil) }.error
    stub_request(:get, ABAIRT).to_return(status: 500)
    result = with_abairt_token { AbairtUsage.search("madra", user: nil) }
    assert_equal :unavailable, result.error
    assert_empty result.entries
  end
end
