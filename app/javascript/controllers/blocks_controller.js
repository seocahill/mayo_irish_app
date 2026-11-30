import { Controller } from "@hotwired/stimulus"
import { t } from "translations"

// Drag-and-drop reordering of a lesson's blocks. SortableJS is imported here,
// on the lesson editor only, so other pages never download it.
export default class extends Controller {
  static targets = ["list"]
  static values = { reorderUrl: String }

  #connection = null

  async connect() {
    const connection = this.#connection = {}
    try {
      const { default: Sortable } = await import("sortablejs")
      if (connection !== this.#connection || !this.hasListTarget) return

      this.sortable = Sortable.create(this.listTarget, {
        handle: "[data-blocks-handle]",
        animation: 150,
        ghostClass: "opacity-40",
        onEnd: () => this.#save()
      })
    } catch (error) {
      if (connection === this.#connection) this.#showFailure()
    }
  }

  disconnect() {
    this.#connection = null
    this.sortable?.destroy()
    this.sortable = null
  }

  #showFailure() {
    if (this.element.querySelector("[data-blocks-failure]")) return
    const note = document.createElement("p")
    note.dataset.blocksFailure = ""
    note.setAttribute("role", "alert")
    note.className = "mb-3 text-sm text-red-700"
    note.textContent = t("js.blocks.failed")
    this.element.prepend(note)
  }

  #save() {
    const ids = [...this.listTarget.children].map(el => el.id.replace("lesson_block_", ""))

    fetch(this.reorderUrlValue, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")?.content
      },
      body: JSON.stringify({ order: ids })
    })
  }
}
