module SearchHelper
  # Render an FTS snippet, escaping the content but turning the highlight
  # sentinels (see Search::HIGHLIGHT_OPEN/CLOSE) into <mark> tags. Escaping
  # first means arbitrary content can never inject markup. A match is marked
  # as Irish (lang="ga") when it is one of the result's Irish words and not
  # one of its English ones; any other match (a word's plural, or anything in
  # grammar and lesson text) when the course's own word lists say it is Irish
  # (see CourseLanguage).
  def highlighted_snippet(snippet, irish: nil, english: nil)
    return "" if snippet.blank?

    irish_words = search_words(irish)
    english_words = search_words(english)
    escaped = ERB::Util.html_escape(snippet)
    pattern = /#{Regexp.escape(Search::HIGHLIGHT_OPEN)}(.*?)#{Regexp.escape(Search::HIGHLIGHT_CLOSE)}/m
    marked = escaped.gsub(pattern) do
      match = Regexp.last_match(1)
      lang = ' lang="ga"' if irish_match?(CGI.unescapeHTML(match), irish_words, english_words)
      %(<mark class="bg-eist/30 text-ink rounded px-0.5"#{lang}>#{match}</mark>)
    end
    marked.html_safe
  end

  # The Irish side of a result, when the result is a word or phrase: a word's
  # title is "irish — english" (see VocabularyItem), a phrase's is its Irish.
  def search_result_irish(result)
    case result.record_type
    when "Phrase" then result.title
    when "VocabularyItem" then result.title.to_s.split(" — ", 2).first
    end
  end

  # The English side of a word result ("irish — english").
  def search_result_english(result)
    result.title.to_s.split(" — ", 2).second if result.record_type == "VocabularyItem"
  end

  # A result's title with its Irish side marked as Irish.
  def search_result_title(result)
    irish = search_result_irish(result)
    return result.title if irish.blank?

    rest = result.title.to_s.delete_prefix(irish)
    safe_join([ irish_tag(irish), rest ])
  end

  private

  def irish_match?(match, irish_words, english_words)
    words = search_words(match)
    in_irish = words.any? && (words - irish_words).empty?
    in_english = words.any? && (words - english_words).empty?
    return in_irish && !in_english if in_irish || in_english

    (@course_language ||= CourseLanguage.current).of(match) == :irish
  end

  # Lower-case words without fadas, the way the search index folds them.
  def search_words(text)
    return [] if text.blank?

    I18n.transliterate(text.to_s).downcase.scan(/[[:alnum:]]+/)
  end
end
