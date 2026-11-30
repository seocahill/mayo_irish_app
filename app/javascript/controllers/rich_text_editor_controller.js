import { Controller } from "@hotwired/stimulus"

// Loads the Lexxy editor (about 400 KB) only when a rich-text field is on the
// page, so learners never download it. Works for full pages and Turbo frames.
export default class extends Controller {
  connect() {
    import("lexxy")
  }
}
