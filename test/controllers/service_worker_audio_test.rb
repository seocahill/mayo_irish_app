require "test_helper"
require "open3"

# Runs the service worker's pure audio helpers in Node, so the range replies
# and the "which recordings belong to this lesson" parsing are tested by
# behaviour, not by text (#319). GitHub's Ubuntu runners ship Node.
class ServiceWorkerAudioTest < ActionDispatch::IntegrationTest
  setup do
    @node = ENV.fetch("NODE", "node")
    skip "Node is not installed" unless system(@node, "--version", out: File::NULL, err: File::NULL)
    get pwa_service_worker_path(format: :js)
    @worker = response.body
  end

  test "byte ranges are answered from the kept clip" do
    results = run_js(<<~JS)
      const blob = new Blob([ "0123456789" ], { type: "audio/mpeg" })
      const out = {}
      for (const range of [ null, "bytes=0-", "bytes=0-1", "bytes=5-", "bytes=-3", "bytes=-20", "bytes=9-100",
                            "bytes=10-", "bytes=12-15", "bytes=3-2", "bytes=0-1,4-5", "nonsense" ]) {
        const r = rangeResponse(blob, range, "audio/mpeg")
        out[range] = [ r.status, r.headers.get("Content-Range"), r.status === 416 ? "" : await r.text() ]
      }
      return out
    JS

    assert_equal [ 200, nil, "0123456789" ], results[""]
    assert_equal [ 206, "bytes 0-9/10", "0123456789" ], results["bytes=0-"]
    assert_equal [ 206, "bytes 0-1/10", "01" ], results["bytes=0-1"]
    assert_equal [ 206, "bytes 5-9/10", "56789" ], results["bytes=5-"]
    assert_equal [ 206, "bytes 7-9/10", "789" ], results["bytes=-3"]
    assert_equal [ 206, "bytes 0-9/10", "0123456789" ], results["bytes=-20"]
    assert_equal [ 206, "bytes 9-9/10", "9" ], results["bytes=9-100"]
    assert_equal [ 416, "bytes */10", "" ], results["bytes=10-"]
    assert_equal [ 416, "bytes */10", "" ], results["bytes=12-15"]
    assert_equal 200, results["bytes=3-2"].first, "an invalid range is ignored"
    assert_equal 200, results["bytes=0-1,4-5"].first
    assert_equal 200, results["nonsense"].first
  end

  test "only a lesson's uploaded word recordings are listed, and external ones make it incomplete" do
    item = vocabulary_items(:house)
    item.audio.attach(io: StringIO.new("0123456789"), filename: "teach.mp3", content_type: "audio/mpeg")
    sign_in_as users(:two)
    get lesson_path(item.lesson)
    page = response.body
    proxy = rails_storage_proxy_path(item.audio)

    results = run_js(<<~JS)
      const page = #{page.to_json}
      const mixed = page + '<audio controls data-word-audio src="https://example.org/clip.mp3"></audio>'
      const block = page + '<audio controls src="https://storage.example.org/lesson.mp3"></audio>'
      return { page: lessonAudio(page), mixed: lessonAudio(mixed), block: lessonAudio(block) }
    JS

    assert_equal({ "paths" => [ proxy ], "complete" => true }, results["page"])
    assert_equal({ "paths" => [ proxy ], "complete" => false }, results["mixed"])
    # Lesson-level recordings (not word audio) don't count either way.
    assert_equal({ "paths" => [ proxy ], "complete" => true }, results["block"])
  end

  test "saved lessons' recordings are wanted newest lesson first, without repeats" do
    a = "/rails/active_storage/blobs/proxy/a--1/a.mp3"
    b = "/rails/active_storage/blobs/proxy/b--2/b.mp3"
    c = "/rails/active_storage/blobs/proxy/c--3/c.mp3"
    results = run_js(<<~JS)
      return wantedAudio([ { audio: [ #{b.to_json}, #{a.to_json} ] }, { audio: [ #{a.to_json}, #{c.to_json}, "/elsewhere.mp3" ] }, { title: "old" } ])
    JS

    assert_equal [ b, a, c ], results
  end

  private

  # Defines the worker's top-level functions and constants without its event
  # listeners, then runs the body and prints its result as JSON.
  def run_js(body)
    source = @worker.gsub(/^self\.addEventListener\(.*?^\}\)\n/m, "")
    script = <<~JS
      globalThis.self = { location: { origin: "http://localhost" }, addEventListener() {}, navigator: {} }
      #{source}
      ;(async () => { #{body} })().then((r) => console.log(JSON.stringify(r === undefined ? null : r, (k, v) => v === null ? null : v)))
    JS
    stdout, stderr, status = Open3.capture3(@node, "--input-type=module", "-e", script)
    assert status.success?, stderr
    JSON.parse(stdout).then { |r| r.is_a?(Hash) ? r.transform_keys { |k| k == "null" ? "" : k } : r }
  end
end
