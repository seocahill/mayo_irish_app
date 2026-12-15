require "test_helper"

class PwaTest < ActionDispatch::IntegrationTest
  test "the manifest describes the installable app without signing in" do
    get pwa_manifest_path(format: :json)

    assert_response :success
    manifest = response.parsed_body
    assert_equal "Gaeilge Mhaigh Eo", manifest["name"]
    assert_equal "standalone", manifest["display"]
    assert_equal "/icon.png", manifest.dig("icons", 0, "src")
  end

  test "the service worker is served" do
    get pwa_service_worker_path(format: :js)

    assert_response :success
    assert_includes response.body, "caches.match"
  end

  test "the service worker precaches the offline page and the app shell" do
    get pwa_service_worker_path(format: :js)

    assert_includes response.body, '"/offline"'
    assert_match %r{"/assets/tailwind-[0-9a-f]+\.css"}, response.body
    assert_no_match(/<%/, response.body)
  end

  test "the offline page renders without signing in" do
    get offline_path

    assert_response :success
    assert_select "h1", text: "You're offline"
    assert_select "main#main h1", 1, "the page's content sits in one main landmark"
  end

  test "the offline page carries no navigation or CSRF token, even when signed in" do
    sign_in_as users(:one) if respond_to?(:sign_in_as, true)
    get offline_path

    assert_select "meta[name=csrf-token]", false
    assert_select "form", false
    assert_select "nav", false
  end

  test "the manifest has a separate maskable icon" do
    get pwa_manifest_path(format: :json)

    icons = response.parsed_body["icons"]
    maskable = icons.find { |i| i["purpose"] == "maskable" }
    assert_equal "/icon-maskable.png", maskable["src"]
    assert File.exist?(Rails.root.join("public/icon-maskable.png"))
    assert_not_equal icons.first["src"], maskable["src"]
  end

  test "the install prompt is captured at app level, not only where the card is" do
    js = File.read(Rails.root.join("app/javascript/application.js"))
    assert_includes js, "beforeinstallprompt"
    assert_includes js, "deferredInstallPrompt"
  end

  test "the layout registers the service worker" do
    assert_includes File.read(Rails.root.join("app/javascript/application.js")), 'register("/service-worker")'
  end

  test "the layout links the manifest and icons" do
    get new_session_path

    assert_select "link[rel=manifest][href=?]", pwa_manifest_path(format: :json)
    assert_select "link[rel=apple-touch-icon][href='/icon.png']"
  end

  test "the service worker keeps recent lessons network-first and clears them on sign in or out" do
    get pwa_service_worker_path(format: :js)
    js = response.body

    assert_includes js, 'const PAGES = "gmh-pages"'
    assert_includes js, "const MAX_PAGES = 10"
    # Lessons are fetched from the network first; the saved copy is only the fallback.
    assert_match(/async function lessonPage[\s\S]*const network = fetch\(request\)[\s\S]*catch/, js)
    assert_includes js, "!response.redirected"
    # Signing in, signing up, signing out, resetting a password or landing on
    # the sign-in page (an expired session) all forget saved lessons.
    assert_includes js, "const FORGET_POSTS = [ /^\\/session$/, /^\\/registration$/, /^\\/passwords(\\/.*)?$/ ]"
    assert_includes js, 'const SIGN_IN_PATH = "/session/new"'
    assert_includes js, "caches.delete(PAGES)"
    # A save started before a sign-out is dropped, and saves run one at a time.
    assert_includes js, "if (started !== generation) return"
    # A barely-working connection falls back to the saved copy.
    assert_includes js, "Promise.race([ network, timeout ])"
    # Turbo frame loads and prefetches are not saved.
    assert_includes js, 'h.get("Turbo-Frame")'
    # Shell assets also go in the long-lived asset cache, so saved lessons keep their styles after a deploy.
    assert_includes js, "await assets.put(url, response.clone())"
  end

  test "the lesson path pattern matches lesson pages only" do
    get pwa_service_worker_path(format: :js)
    pattern = response.body[%r{const LESSON_PATH = /(.+)/$}, 1]
    regex = Regexp.new(pattern.gsub("\\/", "/"))

    assert_match regex, "/lessons/12"
    assert_no_match regex, "/lessons/12/edit"
    assert_no_match regex, "/lessons"
    assert_no_match regex, "/lessons/new"
    assert_match regex, lesson_path(lessons(:one))
  end

  test "the offline page has a hidden place for saved lessons" do
    get offline_path

    assert_select "section#saved-lessons[hidden]"
    assert_select "h2", text: "Saved on this device"
    assert_select "a", text: "Try again"
  end

  test "lesson pages carry a hidden offline bar" do
    sign_in_as users(:two)
    get lesson_path(lessons(:one))

    assert_response :success
    assert_select "[data-controller=connection][hidden][role=status]", text: /You're offline/
    assert_select "h1", text: "Lesson One"
    # The lesson tells the worker it was opened, even when Turbo used a prefetch.
    assert_select "[data-controller=lesson-offline][data-lesson-offline-path-value=?]", lesson_path(lessons(:one))
  end

  test "the service worker keeps a saved lesson's word recordings, capped, and forgets them on sign out" do
    get pwa_service_worker_path(format: :js)
    js = response.body

    assert_includes js, 'const AUDIO = "gmh-audio"'
    assert_includes js, "const MAX_AUDIO_BYTES = 25 * 1024 * 1024"
    assert_includes js, "const MAX_AUDIO_CLIPS = 300"
    # The lesson's recordings are listed with the saved page and fetched after it.
    assert_includes js, "const audio = lessonAudio(html)"
    assert_includes js, "audio_complete: audio.complete"
    assert_includes js, "savePage(path, response.clone(), started).then(() => fillAudio(started))"
    # Downloads are dropped when a sign-out came first, and are made without cookies.
    assert_includes js, "const stored = await queuePages(async () => {\n      if (started !== generation) return false"
    assert_includes js, 'response = await fetch(path, { credentials: "omit" })'
    # One fill at a time, nothing on Data Saver, and a clip already kept is not counted twice.
    assert_includes js, "if (filling) { fillAgain = true; return filling }"
    assert_includes js, "self.navigator.connection.saveData"
    assert_includes js, "if (path in kept) return true"
    # Signing out forgets the recordings along with the pages.
    assert_includes js, "Promise.all([ caches.delete(PAGES), caches.delete(AUDIO) ])"
    # Recordings of lessons no longer saved are dropped with them.
    assert_includes js, "await pruneAudio(wantedAudio(keep))"
    # Byte ranges, which audio elements ask for, are answered from the kept copy.
    assert_includes js, "status: 206"
    assert_includes js, 'status: 416'
    assert_includes js, "event.respondWith(savedAudio(request).catch(() => null).then((hit) => hit || fetch(request)))"
  end

  test "the audio path pattern matches the word recording addresses lesson pages use" do
    item = vocabulary_items(:house)
    item.audio.attach(io: StringIO.new("0123456789"), filename: "teach.mp3", content_type: "audio/mpeg")
    sign_in_as users(:two)
    get lesson_path(item.lesson)
    src = css_select("audio").map { |a| a["src"] }.find { |s| s.include?("/proxy/") }
    assert src, "the lesson shows the recording through the proxy"

    get pwa_service_worker_path(format: :js)
    pattern = response.body[%r{const AUDIO_PATH = /(.+)/$}, 1]
    regex = Regexp.new(pattern.gsub("\\/", "/"))

    assert_match regex, src
    assert_no_match regex, "/rails/active_storage/blobs/redirect/abc--def/teach.mp3"
    assert_no_match regex, "/rails/active_storage/blobs/proxy/abc--def"
    assert_no_match regex, "/lessons/12"
  end

  test "the offline page can mark saved lessons that have their audio" do
    get offline_path

    assert_includes response.body, 'caches.open("gmh-audio")'
    assert_includes response.body, "lesson.audio_complete === true"
    assert_includes response.body, '"with audio"'
    assert_select "section#saved-lessons p", text: /with audio/
  end
end
