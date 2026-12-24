require "test_helper"

# The clip finder lists clips for draft lessons' words too, so learners must
# not reach those clips, or be offered their whole recordings, until the
# lesson is published (#459).
class ListeningClipsInDraftsTest < ActionDispatch::IntegrationTest
  setup do
    @draft = Lesson.create!(number: 9500, title: "Draft", position: 9500, published: false)
    item = @draft.vocabulary_items.create!(irish: "focal", english: "word")
    @clip = ListeningClip.create!(vocabulary_item: item, abairt_entry_id: 950, irish: "an focal sin", english: "that word",
                                  audio_url: "https://clips.test/950", word_count: 3, abairt_recording_id: 95)
  end

  test "learners can't open a draft lesson's clip or use it" do
    sign_in_as(users(:two))

    get listening_clip_path(@clip)
    assert_response :not_found

    assert_no_difference -> { Listen.count } do
      post listening_clip_listen_path(@clip), params: { understood: true }
    end
    assert_response :not_found

    post listening_clip_dictation_path(@clip), params: { heard: "an focal" }
    assert_response :not_found

    patch listening_clip_listening_time_path(@clip), params: { seconds: 30 }
    assert_response :not_found
  end

  test "learners can't open the whole recording only a draft lesson's clip leads to, or log it (#465)" do
    sign_in_as(users(:two))

    get recording_path(95)
    assert_response :not_found

    patch recording_listening_time_path(95), params: { seconds: 30 }
    assert_response :not_found
    assert_empty users(:two).listening_times

    users(:two).listening_times.create!(abairt_recording_id: 95, seconds: 60)
    patch recording_follow_path(95), params: { followed: true }
    assert_response :not_found
    assert_nil users(:two).listening_times.sole.followed
  end

  test "the recording is offered once another clip in a published lesson leads to it" do
    ListeningClip.create!(vocabulary_item: vocabulary_items(:dog), abairt_entry_id: 952, irish: "an madra seo", english: "this dog",
                          audio_url: "https://clips.test/952", word_count: 3, abairt_recording_id: 95)

    assert ListeningClip.recording_offered?(95, to: users(:two))
  end

  test "editors and admins are still offered it" do
    users(:two).update!(editor: true)

    assert ListeningClip.recording_offered?(95, to: users(:two))
    assert ListeningClip.recording_offered?(95, to: users(:admin))
    assert_not ListeningClip.recording_offered?(95, to: users(:one))
  end

  test "an editor can open that recording, as they read drafts" do
    users(:two).update!(editor: true)
    sign_in_as(users(:two))
    stub_request(:get, "https://abairt.com/api/voice_recordings/95").to_return(status: 200, body: {
      id: 95, title: "Draft story", audio_url: "https://abairt.test/95.mp3", lines: []
    }.to_json)

    with_abairt_token { get recording_path(95) }

    assert_response :success
    assert_select "h1", text: "Draft story"
  end

  test "a learner's past conversation that is no longer offered stays listed, without a link" do
    published = ListeningClip.create!(vocabulary_item: vocabulary_items(:dog), abairt_entry_id: 951, irish: "an madra sin", english: "that dog",
                                      audio_url: "https://clips.test/951", word_count: 3, abairt_recording_id: 96, abairt_recording_title: "Offered")
    @clip.update!(abairt_recording_title: "Draft only")
    users(:two).listening_times.create!(abairt_recording_id: 95, seconds: 60)
    users(:two).listening_times.create!(abairt_recording_id: published.abairt_recording_id, seconds: 60)
    sign_in_as(users(:two))

    get listens_path

    assert_select "li", text: /Draft only/
    assert_select "a[href='#{recording_path(95)}']", count: 0
    assert_select "a[href='#{recording_path(96)}']", text: /Offered/
  end

  test "editors can open it, as they read drafts and the reports link to its clips" do
    users(:two).update!(editor: true)
    sign_in_as(users(:two))

    get listening_clip_path(@clip)
    assert_response :success

    get where_taught_path(q: "focal")
    assert_select "a[href='#{listening_clip_path(@clip)}']"
  end

  test "a learner's listen to a clip whose lesson isn't published stays listed, without a Try again link" do
    users(:two).listens.create!(listening_clip: @clip, understood: false)
    published = ListeningClip.create!(vocabulary_item: vocabulary_items(:dog), abairt_entry_id: 951, irish: "an madra sin",
                                      english: "that dog", audio_url: "https://clips.test/951", word_count: 3)
    users(:two).listens.create!(listening_clip: published, understood: true)
    sign_in_as(users(:two))

    get listens_path

    assert_select "audio[src='https://clips.test/950']"
    assert_select "a[href='#{listening_clip_path(@clip)}']", count: 0
    assert_select "a[href='#{listening_clip_path(published)}']"
  end

  test "learners reach it once the lesson is published" do
    @draft.update!(published: true)
    sign_in_as(users(:two))

    get listening_clip_path(@clip)

    assert_response :success
  end

  test "admins can still open and use it" do
    sign_in_as(users(:admin))

    get listening_clip_path(@clip)
    assert_response :success

    post listening_clip_dictation_path(@clip), params: { heard: "an focal" }
    assert_response :success
    patch listening_clip_listening_time_path(@clip), params: { seconds: 30 }
    assert_response :no_content
  end
end
