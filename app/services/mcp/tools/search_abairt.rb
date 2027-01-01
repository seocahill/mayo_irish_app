module Mcp
  module Tools
    # Read-only: what Mayo speakers actually said, from Abairt, for a designer
    # grounding an idea or a proposal in real usage (COURSE_DESIGNER.md §7: "the
    # agent finds it", so spelling comes from a source, never a transcription).
    # The first slice of search_corpus: Abairt only. Results are cached for a day,
    # like the lesson pages' Abairt lookups, to spare Abairt's hourly limit.
    class SearchAbairt < Base
      DEFAULT_LIMIT = 10
      MAX_LIMIT = ::AbairtUsage::MAX_ENTRIES
      MIN_LENGTH = ::AbairtUsage::MIN_LENGTH
      MAX_LENGTH = ::AbairtUsage::MAX_LENGTH
      HOURLY_SEARCHES = ::AbairtUsage::HOURLY_SEARCHES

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
        result = ::AbairtUsage.search(query, user: server_context[:user])
        return error(message_for(result)) unless result.ok?

        count = (limit || DEFAULT_LIMIT).to_i.clamp(1, MAX_LIMIT)
        json_response(query: result.query, total: result.entries.size, truncated: result.truncated,
                      entries: result.entries.first(count).map { |entry| json_for(entry) })
      end

      def self.message_for(result)
        case result.error
        when :too_short then "Give an Irish word or phrase of at least #{MIN_LENGTH} letters to search for."
        when :too_long then "That is too long to search for; give a word or a short phrase (up to #{MAX_LENGTH} letters)."
        when :not_configured then "Abairt isn't connected on this server (no ABAIRT_API_TOKEN), so it can't be searched."
        when :hourly_limit then "You've sent #{HOURLY_SEARCHES} new Abairt searches this hour; try again later."
        when :rate_limited then "Abairt's hourly limit is used up; try again in an hour."
        else "Abairt couldn't be searched just now (#{result.detail})."
        end
      end
      private_class_method :message_for

      def self.json_for(entry)
        {
          abairt_entry_id: entry.abairt_entry_id,
          irish: entry.irish,
          english: entry.english,
          speaker: { name: entry.speaker_name, dialect: entry.dialect },
          confirmed: entry.confirmed,
          audio_url: entry.audio_url
        }
      end
      private_class_method :json_for
    end
  end
end
