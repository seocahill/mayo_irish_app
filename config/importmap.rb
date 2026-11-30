# Pin npm packages by running ./bin/importmap

pin "application"
pin "translations"
pin "playback_speed"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"
# The rich-text editor is only for course editors: not preloaded, imported by
# controllers/rich_text_editor_controller.js where a rich-text field is shown.
# Lexxy imports Active Storage itself when a file is attached.
pin "lexxy", to: "lexxy.min.js", preload: false
pin "@rails/activestorage", to: "activestorage.esm.js", preload: false
# Block reordering in the lesson editor. Served from our own address (vendored
# from the npm package's modular/sortable.esm.js) and imported by
# controllers/blocks_controller.js only on that page.
pin "sortablejs", preload: false # @1.15.6
