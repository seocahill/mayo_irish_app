import { Controller } from "@hotwired/stimulus"
import { t } from "translations"

// Loads the Lexxy editor (about 170 KB compressed) only when a rich-text field
// is on the page, so learners never download it. Works for full pages and
// Turbo frames. If it can't load, the field says so instead of staying blank.
export default class extends Controller {
  connect() {
    import("lexxy").catch(() => this.#showFailure())
  }

  #showFailure() {
    if (this.element.nextElementSibling?.dataset.richTextEditorFailure) return
    const note = document.createElement("p")
    note.dataset.richTextEditorFailure = ""
    note.setAttribute("role", "alert")
    note.className = "mt-2 text-sm text-red-700"
    note.textContent = t("js.rich_text_editor.failed")
    this.element.after(note)
  }
}
