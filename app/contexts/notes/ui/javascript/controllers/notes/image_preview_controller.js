import { Controller } from "@hotwired/stimulus"

// Shows the chosen image before it is uploaded and warns about a file that is
// too large. The server stays authoritative.
export default class extends Controller {
  static targets = ["input", "preview", "image", "filename", "warning"]
  static values = { maxBytes: Number }

  disconnect() {
    this.release()
  }

  show() {
    const file = this.inputTarget.files[0]
    this.release()
    this.previewTarget.hidden = !file
    this.warningTarget.hidden = !file || file.size <= this.maxBytesValue
    if (!file) return

    this.url = URL.createObjectURL(file)
    this.imageTarget.src = this.url
    this.filenameTarget.textContent = file.name
  }

  release() {
    if (this.url) URL.revokeObjectURL(this.url)
    this.url = null
  }
}
