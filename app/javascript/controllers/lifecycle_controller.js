import { Controller } from "@hotwired/stimulus"

// Logs when the controller connects and when actions or custom events arrive.
//
// HTML usage:
//   <div data-controller="lifecycle"
//        data-lifecycle-label-value="Demo"
//        data-action="counter:changed->lifecycle#log">
//     <ul data-lifecycle-target="output"></ul>
//   </div>
export default class extends Controller {
  static targets = ["output"]
  static values = { label: String }

  connect() {
    this.add("connect() ran")
  }

  disconnect() {
    // The element is already being removed, so log to the console instead of
    // trying to add another item to the page.
    console.log(`${this.labelValue}: disconnect() ran`)
  }

  log(event) {
    this.add(`${event.type} event`)
  }

  add(message) {
    if (!this.hasOutputTarget) return

    const item = document.createElement("li")
    item.textContent = `${this.labelValue}: ${message}`
    this.outputTarget.prepend(item)
  }
}
