import { Controller } from "@hotwired/stimulus"

// Shows values and the value-changed callback.
//
// HTML usage:
//   <div data-controller="toggle"
//        data-toggle-open-value="false"
//        data-toggle-hidden-class="hidden">
//     <button data-action="toggle#toggle"
//             data-toggle-target="label">Show details</button>
//     <div data-toggle-target="content" class="hidden">...</div>
//   </div>
export default class extends Controller {
  static targets = ["content", "label"]

  // data-toggle-open-value="true" -> this.openValue
  static values = { open: Boolean }

  // data-toggle-hidden-class="hidden" -> this.hiddenClass
  static classes = ["hidden"]

  connect() {
    this.render()
  }

  toggle() {
    // Changing a value automatically calls openValueChanged().
    this.openValue = !this.openValue
  }

  openValueChanged() {
    this.render()
  }

  render() {
    // Value callbacks can fire before targets are ready in some cases, so
    // guard just to be safe.
    if (!this.hasContentTarget) return

    this.contentTarget.classList.toggle(this.hiddenClass, !this.openValue)

    if (this.hasLabelTarget) {
      this.labelTarget.setAttribute("aria-expanded", this.openValue)
      this.labelTarget.textContent = this.openValue ? "Hide details" : "Show details"
    }
  }
}
