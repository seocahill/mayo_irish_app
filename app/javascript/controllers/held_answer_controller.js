import { Controller } from "@hotwired/stimulus"

// An answer tapped in the daily review while the phone has no signal is held
// on the card instead of leaving the app for the browser's error page: the
// chosen button stays marked, the others are disabled, a line says why, and
// the answer is sent as soon as the connection comes back.
export default class extends Controller {
  static targets = ["status"]

  connect() {
    this.send = () => this.release()
    window.addEventListener("online", this.send)
  }

  disconnect() {
    window.removeEventListener("online", this.send)
  }

  hold(event) {
    if (navigator.onLine || this.held) {
      if (this.held) event.preventDefault()
      return
    }

    event.preventDefault()
    this.held = event.submitter
    this.buttons.forEach((button) => {
      if (button === this.held) {
        button.setAttribute("aria-pressed", "true")
        button.classList.add("border-ink")
      } else {
        button.disabled = true
        button.classList.add("opacity-50")
      }
    })
    this.statusTarget.hidden = false
  }

  release() {
    if (!this.held) return

    const button = this.held
    this.held = null
    this.element.requestSubmit(button)
  }

  get buttons() {
    return Array.from(this.element.querySelectorAll("button[type=submit]"))
  }
}
