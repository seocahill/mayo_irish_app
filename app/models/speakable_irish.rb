# Marks the Irish in a piece of lesson HTML, for screen readers and so the page
# can offer to read it aloud. Bold and italic text is the course's Irish unless
# it's plainly English (a heading, say, or a label such as "Note:"); a table
# cell only counts if it's plainly Irish, since tables mix Irish, English and
# phonetics. Each piece of Irish gets lang="ga". The pieces the voice can read
# also get, in data-speak, the words to read: without phonetics, section
# references or an English gloss after a dash. Fragments such as "-áil" are
# still Irish, so they get lang="ga" but nothing to read. Single letters, such
# as the "n" in a note on eclipsis, aren't marked.
class SpeakableIrish
  # Letters only found in the course's phonetic transcriptions.
  PHONETIC = /[əɴɣçʃːʲɑɪɛɔʊŋɾʒθðɟɲʎ]/

  # English labels and grammar terms the course sets in bold or italics. Text
  # made only of these is never Irish, even when the course's word lists can't
  # tell. Compared as written (fadas kept), so none of them is an Irish word.
  ENGLISH_LABELS = %w[
    note notes nb remember compare see also example examples eg ie cf etc
    and or the of with without before after
    lenition lenited eclipsis eclipsed prefix prefixed suffix
    singular plural genitive dative vocative nominative case
    masculine feminine gender noun nouns verb verbs adjective adjectives adverb adverbs
    pronoun pronouns preposition prepositions prepositional article
    tense past present future conditional imperative habitual autonomous
    relative dependent independent irregular regular
    broad slender consonant consonants vowel vowels stress pronunciation
    exception exceptions
  ].to_set.freeze

  def initialize(html, language: CourseLanguage.current)
    @html = html
    @language = language
  end

  def to_html
    fragment = Nokogiri::HTML5.fragment(@html)
    fragment.css("strong, em").each { |node| mark(node) { |text| @language.of(text) != :english } }
    fragment.css("td").each { |node| mark(node) { |text| @language.of(text) == :irish } }
    fragment.to_html
  end

  private

  # Skips text inside or around Irish already marked to be read, so each piece
  # is read once. Any other lang in the rich text (lang="en", say) doesn't count.
  def mark(node)
    return if node.at_css("[data-speak]") || node.ancestors("[data-speak]").any?

    text = words_to_read(node.text)
    return unless irish_looking?(text) && yield(text)

    node["lang"] = "ga"
    node["data-speak"] = text if readable?(text)
  end

  def words_to_read(text)
    text.sub(/\s[—–]\s.*/m, " ")
      .gsub(%r{/[^/]*/}, " ")
      .gsub(/\([^)]*§[^)]*\)|§\s*[\d.]+/, " ")
      .squish
  end

  # More than a single letter, not phonetics, and not only English labels.
  def irish_looking?(text)
    text.scan(/\p{L}/).size >= 2 && !text.match?(PHONETIC) && !english_label?(text)
  end

  # "N.B." and "e.g." count as "nb" and "eg".
  def english_label?(text)
    words = text.downcase.scan(/\p{L}+(?:\.\p{L}+)*/).map { |word| word.delete(".") }
    words.any? && words.all? { |word| ENGLISH_LABELS.include?(word) }
  end

  # Something the voice can say: not a fragment such as "-áil" or "an t-", or
  # longer than the voice reads.
  def readable?(text)
    text.length <= Pronunciation::MAX_CHARACTERS && !text.start_with?("-") && !text.end_with?("-")
  end
end
