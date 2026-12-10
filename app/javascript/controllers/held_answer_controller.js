import { Controller } from "@hotwired/stimulus"

// An answer tapped in the daily review while the phone has no signal is held
// on the card instead of leaving the app for the browser's error page: the
// chosen button stays marked, the others are disabled, a line says why, and
// the answer is sent as soon as the connection comes back (or when the
// learner taps it again once online, in case the "online" event was missed
// while the phone was locked).
//
// Browsers without event.submitter or form.requestSubmit (iOS before 16) keep
// the old behaviour. navigator.onLine is only false with no network at all, so
// a weak or captive connection still posts and fails as before.
export default class extends Controller {
  static targets = ["status"]
  static values = { heldText: String, sendingText: String }

  connect() {
    this.reset()
    this.send = () => this.release()
    this.wake = () => { if (document.visibilityState === "visible") this.release() }
    this.clear = () => this.reset()
    window.addEventListener("online", this.send)
    document.addEventListener("visibilitychange", this.wake)
    document.addEventListener("turbo:before-cache", this.clear)
  }

  disconnect() {
    window.removeEventListener("online", this.send)
    document.removeEventListener("visibilitychange", this.wake)
    document.removeEventListener("turbo:before-cache", this.clear)
  }

  hold(event) {
    if (this.sending) return event.preventDefault()
    if (this.held) {
      event.preventDefault()
      // A form ignores requestSubmit while its own submit event is running.
      return setTimeout(() => this.release())
    }
    if (navigator.onLine || !event.submitter || typeof this.element.requestSubmit !== "function") return

    event.preventDefault()
    this.held = event.submitter
    this.buttons.forEach((button) => {
      if (button === this.held) button.setAttribute("aria-pressed", "true")
      else button.disabled = true
    })
    this.statusTarget.textContent = this.heldTextValue
  }

  release() {
    if (!this.held || !navigator.onLine) return

    const button = this.held
    this.held = null
    this.element.requestSubmit(button)
    // Only after submitting: the submit runs through hold() again, and a
    // disabled submitter's value isn't sent. From here a second tap is ignored.
    this.sending = true
    button.disabled = true
    this.statusTarget.textContent = this.sendingTextValue
  }

  // A card restored from a cached page starts fresh, with nothing held.
  reset() {
    this.held = null
    this.sending = false
    this.buttons.forEach((button) => {
      button.disabled = false
      button.removeAttribute("aria-pressed")
    })
    this.statusTarget.textContent = ""
  }

  get buttons() {
    return Array.from(this.element.querySelectorAll("button[type=submit]"))
  }
}
