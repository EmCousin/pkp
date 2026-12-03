import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "output"]
  static classes = ["output"]

  disconnect() {
    this.releasePreview()
  }

  preview() {
    const file = this.uploadedFile
    if (!file) return

    this.releasePreview()
    this.previewUrl = URL.createObjectURL(file)

    if (this.outputTarget.nodeName === "IMG") {
      this.outputTarget.src = this.previewUrl
    } else {
      const img = document.createElement("img")
      img.src = this.previewUrl
      img.classList.add(...this.outputClasses)
      img.dataset.imageUploadTarget = "output"
      this.outputTarget.replaceWith(img)
    }
  }

  releasePreview() {
    if (this.previewUrl) {
      URL.revokeObjectURL(this.previewUrl)
      this.previewUrl = null
    }
  }

  get uploadedFile() {
    return this.inputTarget.files && this.inputTarget.files[0]
  }
}
