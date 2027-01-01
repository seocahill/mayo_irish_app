# How Mayo speakers really say a word or phrase: the Abairt entries by Mayo
# speakers whose Irish contains it, exactly as Abairt gives them, confirmed
# transcriptions first. Shared by the search_abairt MCP tool (#481) and the
# Course tools page (#506). Read-only: nothing is saved, and the Irish is never
# corrected.
#
# Results are cached for a day, like the lesson pages' Abairt lookups. Each
# person may send HOURLY_SEARCHES new searches an hour, from the page and the
# connector together (cached repeats don't count): the Abairt token and its
# hourly limit are shared with the lesson pages' recording, form and clip
# lookups, so neither a looping chat nor a busy page can use it up.
#
#   result = AbairtUsage.search("madra", user: current_user)
#   result.ok?             # => true
#   result.entries.first   # => #<data Entry abairt_entry_id=2, irish="Chonaic mé madra", …>
class AbairtUsage
  MIN_LENGTH = 2
  MAX_LENGTH = 100
  # Entries asked of Abairt per search; when it returns this many it may have more.
  MAX_ENTRIES = 20
  HOURLY_SEARCHES = 30

  Entry = Data.define(:abairt_entry_id, :irish, :english, :speaker_name, :dialect, :confirmed, :audio_url) do
    # Only https audio is played on a page (the CSP's media-src allows https).
    def playable? = audio_url.to_s.start_with?("https://")
  end

  # error is nil, or why there are no entries: :too_short, :too_long,
  # :not_configured, :hourly_limit (this person's), :rate_limited (Abairt's) or
  # :unavailable (with Abairt's message in detail).
  Result = Data.define(:query, :entries, :truncated, :error, :detail) do
    def ok? = error.nil?
  end

  def self.search(query, user:, abairt: nil)
    text = query.to_s.squish
    return failure(text, :too_short) if text.length < MIN_LENGTH
    return failure(text, :too_long) if text.length > MAX_LENGTH
    return failure(text, :not_configured) unless AbairtClient.configured?

    key = [ "mcp-search-abairt", text ]
    raw = Rails.cache.read(key)
    if raw.nil?
      return failure(text, :hourly_limit) unless within_hourly_limit?(user)

      raw = Array((abairt || AbairtClient.new).recordings_of(text, limit: MAX_ENTRIES))
      Rails.cache.write(key, raw, expires_in: 1.day)
    end
    entries = raw.grep(Hash).filter_map { |entry| entry_for(entry) }
                 .sort_by.with_index { |entry, i| [ entry.confirmed ? 0 : 1, i ] }

    Result.new(query: text, entries: entries, truncated: raw.size >= MAX_ENTRIES, error: nil, detail: nil)
  rescue AbairtClient::RateLimited
    failure(text, :rate_limited)
  rescue AbairtClient::Error => e
    failure(text, :unavailable, e.message)
  end

  def self.failure(text, error, detail = nil)
    Result.new(query: text, entries: [], truncated: false, error: error, detail: detail)
  end
  private_class_method :failure

  def self.within_hourly_limit?(user)
    uses = Rails.cache.increment([ "mcp-search-abairt-uses", user&.id ], 1, expires_in: 1.hour)
    uses.nil? || uses <= HOURLY_SEARCHES
  end
  private_class_method :within_hourly_limit?

  def self.entry_for(entry)
    irish = entry["word_or_phrase"].to_s.squish
    return if irish.blank?

    speaker = entry["speaker"].is_a?(Hash) ? entry["speaker"] : {}

    Entry.new(
      abairt_entry_id: entry["id"],
      irish: irish,
      english: entry["translation"].to_s.squish.presence,
      speaker_name: speaker["name"].to_s.squish.presence,
      dialect: speaker["dialect"].to_s.presence,
      confirmed: entry["status"].to_s != "unconfirmed",
      audio_url: entry["audio_url"].to_s.presence
    )
  end
  private_class_method :entry_for
end
