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

      tool_name "search_abairt"
      description "Search Abairt, the corpus of Mayo Irish recordings, for entries by Mayo speakers whose Irish " \
                  "contains the given word or phrase (type it in Irish as it is written; Abairt matches the Irish, not " \
                  "the English). Use it to find how Mayo speakers really say something, to offer candidates with audio " \
                  "when a designer's dictated Irish is unclear, or to find a quote to attach to a proposal with " \
                  "add_proposal_evidence (source: the speaker and Abairt entry id). Returns query, total and entries: " \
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
        return error("Abairt isn't connected on this server (no ABAIRT_API_TOKEN), so it can't be searched.") unless AbairtClient.configured?

        count = (limit || DEFAULT_LIMIT).to_i.clamp(1, MAX_LIMIT)
        entries = Rails.cache.fetch([ "mcp-search-abairt", text.downcase ], expires_in: 1.day) do
          AbairtClient.new.recordings_of(text, limit: MAX_LIMIT)
        end
        found = entries.filter_map { |entry| entry_for(entry) }.sort_by.with_index { |entry, i| [ entry[:confirmed] ? 0 : 1, i ] }

        json_response(query: text, total: found.size, entries: found.first(count))
      rescue AbairtClient::RateLimited
        error("Abairt's hourly limit is used up; try again in an hour.")
      rescue AbairtClient::Error => e
        error("Abairt couldn't be searched just now (#{e.message}).")
      end

      def self.entry_for(entry)
        irish = entry["word_or_phrase"].to_s.squish
        return if irish.blank?

        {
          abairt_entry_id: entry["id"],
          irish: irish,
          english: entry["translation"].to_s.squish.presence,
          speaker: { name: entry.dig("speaker", "name")&.squish.presence, dialect: entry.dig("speaker", "dialect").presence },
          confirmed: entry["status"].to_s != "unconfirmed",
          audio_url: entry["audio_url"].presence
        }
      end
      private_class_method :entry_for
    end
  end
end
