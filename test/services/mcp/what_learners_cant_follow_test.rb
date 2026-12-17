require "test_helper"

class Mcp::WhatLearnersCantFollowTest < ActiveSupport::TestCase
  setup do
    @lesson = lessons(:one)
    @item = vocabulary_items(:dog)
    @learner = users(:two)
  end

  def clip(entry_id, item: @item, **attrs)
    ListeningClip.create!(vocabulary_item: item, abairt_entry_id: entry_id, irish: "one madra #{entry_id}", english: "a phrase",
                          audio_url: "https://clips.test/#{entry_id}", word_count: 3, **attrs)
  end

  def data(**args) = JSON.parse(Mcp::Tools::WhatLearnersCantFollow.call(server_context: {}, **args).content.first[:text])

  test "lists the clips and recordings learners can't make out, with figures, speaker, word and lesson" do
    hard = clip(1, speaker_name: "Speaker A", speaker_dialect: "erris", abairt_recording_id: 15, abairt_recording_title: "A Story")
    @learner.listens.create!(listening_clip: hard, understood: false)
    users(:newcomer).listens.create!(listening_clip: hard, understood: true)
    users(:one).listens.create!(listening_clip: hard, understood: false) # not approved yet: left out
    users(:admin).listens.create!(listening_clip: hard, understood: false)
    @learner.listening_times.create!(abairt_recording_id: 15, seconds: 60, followed: false)
    RecordingQuestion.create!(abairt_recording_id: 15, question: "Who is speaking?", answer: "A farmer")

    result = data

    assert_equal %w[clips clips_more recordings recordings_more], result.keys
    lesson = { "number" => @lesson.number, "title" => @lesson.title, "published" => @lesson.published? }
    assert_equal({ "id" => hard.id, "irish" => "one madra 1", "english" => "a phrase",
                   "speaker" => { "name" => "Speaker A", "dialect" => "erris" },
                   "recording" => { "abairt_recording_id" => 15, "title" => "A Story" },
                   "word" => { "id" => @item.id, "irish" => "madra", "english" => @item.english },
                   "lesson" => lesson, "answers" => 2, "not_yet" => 1, "not_yet_percent" => 50 }, result["clips"].sole)
    assert_equal({ "abairt_recording_id" => 15, "title" => "A Story", "lesson" => lesson, "questions" => 1,
                   "answers" => 1, "not_yet" => 1, "not_yet_percent" => 100 }, result["recordings"].sole)
    assert_equal [ false, false ], result.values_at("clips_more", "recordings_more")
  end

  test "a clip with no speaker or recording gives nulls, and hidden clips are left out" do
    plain = clip(2)
    hidden = clip(3, status: "hidden")
    [ plain, hidden ].each { |c| @learner.listens.create!(listening_clip: c, understood: false) }

    entry = data(kind: "clips")["clips"].sole

    assert_equal plain.id, entry["id"]
    assert_equal({ "name" => nil, "dialect" => nil }, entry["speaker"])
    assert_nil entry["recording"]
  end

  test "a recording with no title gives null, and admins and unapproved learners don't count" do
    clip(8, abairt_recording_id: 30, abairt_recording_title: "")
    @learner.listening_times.create!(abairt_recording_id: 30, seconds: 60, followed: false)
    users(:admin).listening_times.create!(abairt_recording_id: 30, seconds: 60, followed: false)
    users(:one).listening_times.create!(abairt_recording_id: 30, seconds: 60, followed: true)

    entry = data(kind: "recordings")["recordings"].sole

    assert_nil entry["title"]
    assert_equal [ 1, 1 ], entry.values_at("answers", "not_yet")
  end

  test "says when there are more recordings than it lists" do
    (Mcp::Tools::WhatLearnersCantFollow::LIMIT + 1).times do |n|
      clip(200 + n, abairt_recording_id: 500 + n)
      @learner.listening_times.create!(abairt_recording_id: 500 + n, seconds: 60, followed: false)
    end

    result = data(kind: "recordings")

    assert_equal Mcp::Tools::WhatLearnersCantFollow::LIMIT, result["recordings"].size
    assert result["recordings_more"]
  end

  test "only clips or only recordings" do
    assert_equal %w[clips clips_more], data(kind: "clips").keys
    assert_equal %w[recordings recordings_more], data(kind: "recordings").keys
  end

  test "a lesson keeps its own clips, and recordings behind one of them even when an earlier lesson leads to it first" do
    later = Lesson.create!(number: 97, title: "Later lesson", position: 99)
    later_item = later.vocabulary_items.create!(irish: "focal", english: "word")
    clip(4, abairt_recording_id: 20)
    later_clip = clip(5, item: later_item, abairt_recording_id: 20)
    other = clip(6, abairt_recording_id: 21)
    [ later_clip, other ].each { |c| @learner.listens.create!(listening_clip: c, understood: false) }
    @learner.listening_times.create!(abairt_recording_id: 20, seconds: 60, followed: false)
    @learner.listening_times.create!(abairt_recording_id: 21, seconds: 60, followed: false)

    result = data(lesson: 97)

    assert_equal [ later_clip.id ], result["clips"].map { |c| c["id"] }
    assert_equal [ 20 ], result["recordings"].map { |r| r["abairt_recording_id"] }
    assert_equal @lesson.number, result["recordings"].sole.dig("lesson", "number")
    assert_equal [ 20, 21 ], data(lesson: @lesson.number)["recordings"].map { |r| r["abairt_recording_id"] }.sort
  end

  test "says when there are more than it lists" do
    (Mcp::Tools::WhatLearnersCantFollow::LIMIT + 1).times do |n|
      @learner.listens.create!(listening_clip: clip(100 + n), understood: false)
    end

    result = data(kind: "clips")

    assert_equal Mcp::Tools::WhatLearnersCantFollow::LIMIT, result["clips"].size
    assert result["clips_more"]
  end

  test "no learner is named" do
    @learner.listens.create!(listening_clip: clip(7), understood: false)

    assert_not_includes Mcp::Tools::WhatLearnersCantFollow.call(server_context: {}).content.first[:text], @learner.email_address
  end

  test "an unknown lesson or kind is an error, and the tool only reads" do
    assert Mcp::Tools::WhatLearnersCantFollow.call(server_context: {}, lesson: 999).error?
    assert Mcp::Tools::WhatLearnersCantFollow.call(server_context: {}, kind: "everything").error?
    assert Mcp::Tools::WhatLearnersCantFollow.annotations.read_only_hint
  end
end
