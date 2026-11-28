import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["master", "toggle", "course", "fallback"]

  connect() {
    this.refresh()
    this.toggleTarget.hidden = false
    this.fallbackTarget.hidden = true
  }

  disconnect() {
    this.toggleTarget.hidden = true
    this.fallbackTarget.hidden = false
  }

  toggleAll() {
    this.courseTargets.forEach((checkbox) => {
      checkbox.checked = this.masterTarget.checked
    })
    this.refresh()
  }

  refresh() {
    const selected = this.courseTargets.filter((checkbox) => checkbox.checked).length
    this.masterTarget.checked = this.courseTargets.length > 0 && selected === this.courseTargets.length
    this.masterTarget.indeterminate = selected > 0 && selected < this.courseTargets.length
    this.masterTarget.disabled = this.courseTargets.length === 0
  }
}
