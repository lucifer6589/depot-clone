import { Controller } from "@hotwired/stimulus"

// A small counter that shows targets, actions, values, and classes.
//
// HTML usage:
//   <div data-controller="counter"
//        data-counter-step-value="1"
//        data-counter-start-value="0"
//        data-counter-positive-class="text-green-700"
//        data-counter-negative-class="text-red-700">
//     <span data-counter-target="count"></span>
//     <span data-counter-target="status"></span>
//     <button data-action="counter#increment">+1</button>
//   </div>
export default class extends Controller {
  static targets = ["count", "status"]

  // data-counter-step-value="1"  -> this.stepValue
  // data-counter-start-value="10" -> this.startValue
  static values = {
    step: { type: Number, default: 1 },
    start: { type: Number, default: 0 }
  }

  // data-counter-positive-class="text-green-700"
  // data-counter-negative-class="text-red-700"
  static classes = ["positive", "negative"]

  connect() {
    this.count = this.startValue
    this.render()
  }

  increment(event) {
    // Actions can receive parameters from the clicked element:
    // data-counter-step-param="5" -> event.params.step
    const step = Number(event.params.step || this.stepValue)
    this.count += step
    this.render()
  }

  decrement() {
    this.count -= this.stepValue
    this.render()
  }

  reset() {
    this.count = this.startValue
    this.render()
  }

  render() {
    this.countTarget.textContent = this.count

    this.countTarget.classList.toggle(this.positiveClass, this.count > 0)
    this.countTarget.classList.toggle(this.negativeClass, this.count < 0)

    this.statusTarget.textContent =
      this.count === 0 ? "zero" : this.count > 0 ? "positive" : "negative"

    // A custom event other controllers can listen for:
    // data-action="counter:changed->some-controller#handler"
    this.dispatch("changed", { detail: { value: this.count } })
  }
}
