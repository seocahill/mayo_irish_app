module Mcp
  module Tools
    # Read-only: what Mayo speakers actually said, from Abairt, for a designer
    # grounding an idea or a proposal in real usage (COURSE_DESIGNER.md §7: "the
    # agent finds it", so spelling comes from a source, never a transcription).
    # The first slice of search_corpus: Abairt only. Results are cached for a day,
    # like the lesson pages' Abairt lookups, to spare Abairt's hourly limit.
    class SearchAbairt < Base
      DEFAULT_LIMIT = 10
      MAX_LIMIT = 20
      MIN_LENGTH = 2
      MAX_LENGTH = 100
      # Searches one person may send to Abairt an hour (cached repeats don't
      # count). The Abairt token and its hourly limit are shared with the lesson
      # pages' recording, form and clip lookups, so a looping chat can't use it up.
      HOURLY_SEARCHES = 30

      tool_name "search_abairt"
      description "Search Abairt, the corpus of Mayo Irish recordings, for entries by Mayo speakers whose Irish " \
                  "contains the given word or phrase (type it in Irish as it is written; Abairt matches the Irish, not " \
                  "the English). Use it to find how Mayo speakers really say something, to offer candidates with audio " \
                  "when a designer's dictated Irish is unclear, or to find a quote to attach to a proposal with " \
                  "add_proposal_evidence (source: the speaker and Abairt entry id). Returns query, total (how many entries " \
                  "were found among the first #{MAX_LIMIT} Abairt returned), truncated (true when Abairt may have more) and entries: " \
                  "abairt_entry_id, irish and english exactly as Abairt gives them (english may be null), speaker " \
                  "(name and dialect, either may be null), confirmed (false when Abairt marks the transcription not " \
                  "yet confirmed) and audio_url. Confirmed entries come first. Quote the Irish word for word with the " \
                  "speaker; never correct it. Read-only: nothing is saved."
      annotations(
        title: "Search Abairt",
        read_only_hint: true,
        destructive_hint: false,
        idempotent_hint: true,
        open_world_hint: true
      )
      input_schema(
        properties: {
          query: { type: "string", description: "The Irish word or phrase to find, as written" },
          limit: { type: "integer", minimum: 1, maximum: MAX_LIMIT,
                   description: "How many entries (default #{DEFAULT_LIMIT}, max #{MAX_LIMIT})" }
        },
        required: [ "query" ]
      )

      def self.call(query:, server_context:, limit: nil)
        text = query.to_s.squish
        return error("Give an Irish word or phrase of at least #{MIN_LENGTH} letters to search for.") if text.length < MIN_LENGTH
        return error("That is too long to search for; give a word or a short phrase (up to #{MAX_LENGTH} letters).") if text.length > MAX_LENGTH
        return error("Abairt isn't connected on this server (no ABAIRT_API_TOKEN), so it can't be searched.") unless AbairtClient.configured?

        key = [ "mcp-search-abairt", text ]
        entries = Rails.cache.read(key)
        if entries.nil?
          return error("You've sent #{HOURLY_SEARCHES} new Abairt searches this hour; try again later.") unless within_hourly_limit?(server_context[:user])

          entries = Array(AbairtClient.new.recordings_of(text, limit: MAX_LIMIT))
          Rails.cache.write(key, entries, expires_in: 1.day)
        end
        found = entries.grep(Hash).filter_map { |entry| entry_for(entry) }
                       .sort_by.with_index { |entry, i| [ entry[:confirmed] ? 0 : 1, i ] }
        count = (limit || DEFAULT_LIMIT).to_i.clamp(1, MAX_LIMIT)

        json_response(query: text, total: found.size, truncated: entries.size >= MAX_LIMIT, entries: found.first(count))
      rescue AbairtClient::RateLimited
        error("Abairt's hourly limit is used up; try again in an hour.")
      rescue AbairtClient::Error => e
        error("Abairt couldn't be searched just now (#{e.message}).")
      end

      def self.within_hourly_limit?(user)
        uses = Rails.cache.increment([ "mcp-search-abairt-uses", user&.id ], 1, expires_in: 1.hour)
        uses.nil? || uses <= HOURLY_SEARCHES
      end
      private_class_method :within_hourly_limit?

      def self.entry_for(entry)
        irish = entry["word_or_phrase"].to_s.squish
        return if irish.blank?

        speaker = entry["speaker"].is_a?(Hash) ? entry["speaker"] : {}

        {
          abairt_entry_id: entry["id"],
          irish: irish,
          english: entry["translation"].to_s.squish.presence,
          speaker: { name: speaker["name"].to_s.squish.presence, dialect: speaker["dialect"].to_s.presence },
          confirmed: entry["status"].to_s != "unconfirmed",
          audio_url: entry["audio_url"].to_s.presence
        }
      end
      private_class_method :entry_for
    end
  end
end
