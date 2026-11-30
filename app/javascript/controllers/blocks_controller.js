import { Controller } from "@hotwired/stimulus"

// Drag-and-drop reordering of a lesson's blocks. SortableJS is imported here,
// on the lesson editor only, so other pages never download it.
export default class extends Controller {
  static targets = ["list"]
  static values = { reorderUrl: String }

  async connect() {
    const { default: Sortable } = await import("sortablejs")
    if (!this.element.isConnected || this.sortable) return

    this.sortable = Sortable.create(this.listTarget, {
      handle: "[data-blocks-handle]",
      animation: 150,
      ghostClass: "opacity-40",
      onEnd: () => this.#save()
    })
  }

  disconnect() {
    this.sortable?.destroy()
    this.sortable = null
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
