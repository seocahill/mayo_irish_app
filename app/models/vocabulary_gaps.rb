# Read-only report for course designers: per lesson, which vocabulary items
# still lack a genitive, a plural or a speaker recording.
class VocabularyGaps
  THEMES_FILE = Rails.root.join("config/course_themes.yml")
  THIN = 3

  Theme = Struct.new(:name, :count, :examples, keyword_init: true)

  Row = Struct.new(:lesson, :items, keyword_init: true) do
    def missing(item)
      VocabularyGaps.missing_for(item)
    end
  end

  def self.missing_for(item)
    missing = []
    if item.part_of_speech == "noun"
      missing << :genitive if item.genitive.blank?
      missing << :plural if item.plural.blank?
    end
    missing << :recording unless item.audio_url.present? || item.audio.attached?
    missing
  end

  def rows
    @rows ||= build_rows
  end

  def build_rows
    Lesson.includes(vocabulary_items: { audio_attachment: :blob }).order(:position, :number).filter_map do |lesson|
      items = lesson.vocabulary_items.select { |i| self.class.missing_for(i).any? }
      Row.new(lesson: lesson, items: items) if items.any?
    end
  end

  def totals
    all = rows.flat_map(&:items)
    %i[genitive plural recording].index_with { |k| all.count { |i| self.class.missing_for(i).include?(k) } }
  end

  UNCLASSIFIED_PER_PAGE = 50

  # Words an editor hasn't yet marked as a noun, verb and so on. Gaps for
  # genitive and plural are only counted once a word is marked as a noun.
  def unclassified_count
    @unclassified_count ||= VocabularyItem.unclassified.count
  end

  def unclassified(page: 1)
    VocabularyItem.unclassified.includes(:lesson).order(:lesson_id, :position, :id)
                  .offset((page.to_i.clamp(1, 10_000) - 1) * UNCLASSIFIED_PER_PAGE).limit(UNCLASSIFIED_PER_PAGE)
  end

  Repeat = Struct.new(:irish, :items, keyword_init: true)

  # Irish words that appear in more than one lesson (same spelling, matched as
  # RepeatedWords does). A prompt for designers: a repeat may be deliberate.
  def repeats
    @repeats ||= build_repeats
  end

  # Everyday themes with few vocabulary items (matched by whole English word
  # against each item's gloss), thinnest first. Read-only prompt for designers.
  def thin_themes
    @thin_themes ||= build_themes.select { |t| t.count < THIN }.sort_by { |t| [ t.count, t.name ] }
  end

  Silent = Struct.new(:lesson, :count, keyword_init: true)

  # Lessons with vocabulary where not one word has a speaker recording, so
  # designers can see where native audio is wholly missing. Read-only.
  def silent_lessons
    @silent_lessons ||= Lesson.includes(vocabulary_items: { audio_attachment: :blob }).order(:position, :number).filter_map do |lesson|
      items = lesson.vocabulary_items.to_a
      next if items.empty? || items.any? { |i| !self.class.missing_for(i).include?(:recording) }

      Silent.new(lesson: lesson, count: items.size)
    end
  end

  Unpractised = Struct.new(:lesson, :count, keyword_init: true)

  # Lessons with vocabulary but no exercises and no phrases, so designers can
  # see where there is nothing to practise the words on. Read-only.
  def unpractised_lessons
    @unpractised_lessons ||= Lesson.includes(:vocabulary_items, :exercises, :phrases).order(:position, :number).filter_map do |lesson|
      next if lesson.vocabulary_items.empty? || lesson.exercises.any? || lesson.phrases.any?

      Unpractised.new(lesson: lesson, count: lesson.vocabulary_items.size)
    end
  end

  Unanswered = Struct.new(:lesson, :count, keyword_init: true)

  # Lessons with exercises that no editor has written an answer for yet, with
  # how many. Learners only see an exercise once it has an answer. Read-only.
  def unanswered_lessons
    @unanswered_lessons ||= begin
      counts = Exercise.where.not(id: Exercise.answered.select(:id)).group(:lesson_id).count
      Lesson.where(id: counts.keys).order(:position, :number).map do |lesson|
        Unanswered.new(lesson: lesson, count: counts[lesson.id])
      end
    end
  end

  Ungrammared = Struct.new(:lesson, :count, keyword_init: true)

  # Lessons with vocabulary but no grammar rules, so designers can see where no
  # grammar point is taught yet. Read-only.
  def ungrammared_lessons
    @ungrammared_lessons ||= Lesson.includes(:vocabulary_items, :grammar_rules).order(:position, :number).filter_map do |lesson|
      next if lesson.vocabulary_items.empty? || lesson.grammar_rules.any?

      Ungrammared.new(lesson: lesson, count: lesson.vocabulary_items.size)
    end
  end

  Unrevised = Struct.new(:lesson, :rules, keyword_init: true) do
    def count = rules.size
  end

  # Grammar rules that never come back in the daily review: none of their
  # example phrases (the rule's own, or its sections') is one that becomes a
  # review card (Phrase.reviewable: English given, both short enough) or
  # already has one. Cards are built when a learner opens the lesson, so this
  # asks whether a phrase qualifies, not whether its card exists yet.
  # Lesson by lesson, rules in the lesson's order. Read-only.
  def unrevised_rule_lessons
    @unrevised_rule_lessons ||= begin
      reviewed = Phrase.reviewable.or(Phrase.where(id: QuizQuestion.phrase_cards.select(:source_id)))
                       .where.not(source_id: nil)
      by_section = GrammarSection.where(id: reviewed.where(source_type: "GrammarSection").select(:source_id)).select(:grammar_rule_id)
      GrammarRule.where.not(id: reviewed.where(source_type: "GrammarRule").select(:source_id))
                 .where.not(id: by_section).joins(:lesson).includes(:lesson)
                 .order("lessons.position", "lessons.number", :position, :number)
                 .group_by(&:lesson).map { |lesson, rules| Unrevised.new(lesson: lesson, rules: rules) }
    end
  end

  Unlistened = Struct.new(:lesson, :count, keyword_init: true)

  # Lessons with vocabulary where no word has a listed listening clip, so
  # designers can see where learners have no native phrase to work out. Read-only.
  def unlistened_lessons
    @unlistened_lessons ||= begin
      with_clips = VocabularyItem.where(id: ListeningClip.listed.select(:vocabulary_item_id)).distinct.pluck(:lesson_id)
      Lesson.includes(:vocabulary_items).where.not(id: with_clips).order(:position, :number).filter_map do |lesson|
        Unlistened.new(lesson: lesson, count: lesson.vocabulary_items.size) if lesson.vocabulary_items.any?
      end
    end
  end

  Unquestioned = Struct.new(:lesson, :recordings, keyword_init: true) do
    def count = recordings.size
  end
  Recording = Struct.new(:id, :title, keyword_init: true)

  # Whole conversations (the Abairt recordings behind listed listening clips)
  # with no questions to listen for yet, under the first lesson in the course
  # that leads to each, so designers can see where to write some. Read-only.
  def unquestioned_lessons
    @unquestioned_lessons ||= begin
      rows = ListeningClip.listed.where.not(abairt_recording_id: nil)
                          .where.not(abairt_recording_id: RecordingQuestion.select(:abairt_recording_id))
                          .joins(vocabulary_item: :lesson).order("lessons.position", "lessons.number", :abairt_recording_id)
                          .pluck("lessons.id", :abairt_recording_id, :abairt_recording_title)
      titles = rows.group_by(&:second).transform_values { |same| same.map(&:last).find(&:present?) }
      rows = rows.uniq(&:second)
      lessons = Lesson.where(id: rows.map(&:first)).index_by(&:id)
      rows.group_by(&:first).map do |lesson_id, recordings|
        Unquestioned.new(lesson: lessons.fetch(lesson_id),
                         recordings: recordings.map { |_, id, _| Recording.new(id: id, title: titles[id]) })
      end
    end
  end

  Uncredited = Struct.new(:lesson, :count, keyword_init: true)

  # Lessons where some words have a recording but no named speaker, so
  # designers can credit the people who recorded them. Read-only.
  def uncredited_lessons
    @uncredited_lessons ||= Lesson.includes(vocabulary_items: { audio_attachment: :blob }).order(:position, :number).filter_map do |lesson|
      count = lesson.vocabulary_items.count { |i| (i.audio_url.present? || i.audio.attached?) && i.audio_credit.blank? }
      Uncredited.new(lesson: lesson, count: count) if count.positive?
    end
  end

  Unread = Struct.new(:lesson, :count, keyword_init: true)

  # Lessons with vocabulary but no reading text, so designers can see where
  # there is no passage to read and hear. Read-only.
  def unread_lessons
    @unread_lessons ||= Lesson.includes(:vocabulary_items, :text_passages).order(:position, :number).filter_map do |lesson|
      next if lesson.vocabulary_items.empty? || lesson.text_passages.any? || lesson.read_attribute(:texts).present?

      Unread.new(lesson: lesson, count: lesson.vocabulary_items.size)
    end
  end

  Unreviewed = Struct.new(:lesson, :count, keyword_init: true)

  # Lessons with vocabulary that no editor has marked reviewed, so designers can
  # see which lessons still need a native-speaker check. Read-only.
  def unreviewed_lessons
    @unreviewed_lessons ||= Lesson.includes(:vocabulary_items).where(reviewed_at: nil).order(:position, :number).filter_map do |lesson|
      Unreviewed.new(lesson: lesson, count: lesson.vocabulary_items.size) if lesson.vocabulary_items.any?
    end
  end

  Unsourced = Struct.new(:lesson, :count, keyword_init: true)

  # Lessons with words that have no source note, so designers can see where
  # provenance (book and page, or speaker) still needs recording. Read-only.
  def unsourced_lessons
    @unsourced_lessons ||= Lesson.includes(:vocabulary_items).order(:position, :number).filter_map do |lesson|
      missing = lesson.vocabulary_items.count { |item| item.source.blank? }
      Unsourced.new(lesson: lesson, count: missing) if missing.positive?
    end
  end

  Early = Struct.new(:item, :used_in, :taught_in, keyword_init: true)
  EARLY_MIN_LETTERS = 3

  # Words a curriculum lesson teaches that already turn up in an earlier
  # curriculum lesson's reading text, phrases or exercises: a prompt to move the
  # word earlier, gloss it where it first appears, or leave it. Whole words,
  # case and accents aside; mutated forms are not matched. Read-only.
  def early_words
    @early_words ||= build_early_words
  end

  # Lessons with no vocabulary at all, so designers can see which lessons are
  # still empty shells. Read-only.
  def empty_lessons
    @empty_lessons ||= Lesson.where.not(id: VocabularyItem.select(:lesson_id)).order(:position, :number).to_a
  end

  private

  def self.stem(word)
    word.delete_suffix("'s").sub(/(?<=[a-z])(es|s)\z/, "")
  end

  def self.themes_config
    @themes_config ||= Array(YAML.safe_load_file(THEMES_FILE)).filter_map do |t|
      words = Array(t["keywords"]).map { |k| stem(k.to_s.downcase) }.reject(&:blank?)
      { name: t["name"].to_s, words: words.to_set } if t.is_a?(Hash) && t["name"].present?
    end
  end

  def build_themes
    glosses = VocabularyItem.order(:id).pluck(:english, :irish).map do |en, ga|
      [ en.to_s.downcase.scan(/[a-z]+/).map { |w| self.class.stem(w) }.to_set, ga ]
    end
    self.class.themes_config.map do |theme|
      hits = glosses.select { |tokens, _| tokens.intersect?(theme[:words]) }
      Theme.new(name: theme[:name], count: hits.size, examples: hits.first(THIN).map(&:last).uniq)
    end
  end

  def build_early_words
    lessons = Lesson.curriculum.order(:position, :number)
                    .includes(:vocabulary_items, :exercises, :phrases, text_passages: :rich_text_body).to_a
    # Each lesson's words once, as a set for single words and as one padded
    # string for phrases, so each check is a lookup rather than a scan.
    # Exercise prompts are often English ("too much water"), so there the
    # fadas must match too, or "much" would count as múch.
    folded = lessons.map { |lesson| early_words_in(used_text(lesson)) }
    accented = lessons.map { |lesson| early_words_in(exercise_text(lesson), fold: false) }
    lookups = folded.zip(accented).map { |f, a| [ f.to_set, " #{f.join(' ')} ", a.to_set, " #{a.join(' ')} " ] }

    first_taught = {}
    lessons.each_with_index do |lesson, index|
      lesson.vocabulary_items.each do |item|
        early_forms(item.irish).each do |form|
          key = early_words_in(form)
          next if key.join.delete("'").length < EARLY_MIN_LETTERS

          first_taught[key] ||= [ index, item, early_words_in(form, fold: false) ]
        end
      end
    end

    found = first_taught.filter_map do |key, (index, item, accented_key)|
      used = (0...index).find do |earlier|
        set, text, accented_set, accented_text = lookups[earlier]
        early_match?(key, set, text) || early_match?(accented_key, accented_set, accented_text)
      end
      Early.new(item: item, used_in: lessons[used], taught_in: lessons[index]) if used
    end
    # One row per item, at its earliest use, even when two of its forms match.
    found.group_by(&:item).values.map { |rows| rows.min_by { |e| [ e.used_in.position, e.used_in.number ] } }
         .sort_by { |e| [ e.used_in.position, e.used_in.number, e.item.irish.downcase ] }
  end

  # The forms an entry teaches: notes in brackets dropped, alternatives split,
  # so "mar (go/nach)" is "mar" and "mé, mise" is "mé" and "mise".
  def early_forms(irish)
    irish.to_s.gsub(/\([^)]*\)/, " ").split(%r{[,/;]}).map(&:strip).reject(&:empty?)
  end

  # Words as IrishText splits them, with quote marks around speech taken off
  # ('Tá ... beag') while elisions such as b' stay.
  def early_words_in(text, fold: true)
    words = fold ? IrishText.words(text) : text.to_s.unicode_normalize(:nfc).downcase.tr("’", "'").scan(/[\p{L}']+/)
    words.map { |word| word.length > 2 ? word.gsub(/\A'+|'+\z/, "") : word }.reject(&:empty?)
  end

  def early_match?(key, set, text)
    return false if key.empty?

    key.one? ? set.include?(key.first) : text.include?(" #{key.join(' ')} ")
  end

  # The Irish a learner meets in a lesson without it being taught there.
  def used_text(lesson)
    [ *lesson.text_passages.map { |passage| passage.body&.to_plain_text }, lesson.read_attribute(:texts),
      *lesson.phrases.map(&:irish) ].compact.join("\n")
  end

  def exercise_text(lesson)
    lesson.exercises.flat_map { |exercise| [ exercise.prompt, exercise.answer ] }.compact.join("\n")
  end

  # Matched the same way as the Words taught more than once page (RepeatedWords),
  # keeping one word per lesson, so a word twice in one lesson only isn't listed.
  def build_repeats
    RepeatedWords.new.groups.filter_map do |group|
      items = group.items.uniq(&:lesson_id)
      Repeat.new(irish: group.irish, items: items) if items.size > 1
    end.sort_by { |r| r.irish.downcase }
  end
end
