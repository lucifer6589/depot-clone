import { Controller } from "@hotwired/stimulus"

// A live filter that shows target collections and input events.
//
// HTML usage:
//   <div data-controller="filter">
//     <input data-filter-target="input"
//            data-action="input->filter#filter keydown.esc->filter#clear">
//     <span data-filter-target="count"></span>
//     <li data-filter-target="item">Ruby</li>
//     <p data-filter-target="empty" hidden>No matches</p>
//   </div>
export default class extends Controller {
  static targets = ["input", "item", "empty", "count"]

  connect() {
    this.filter()
  }

  filter() {
    const query = this.inputTarget.value.trim().toLowerCase()
    let visible = 0

    this.itemTargets.forEach((item) => {
      const matches = item.textContent.toLowerCase().includes(query)
      item.hidden = !matches
      if (matches) visible += 1
    })

    this.countTarget.textContent = visible
    this.emptyTarget.hidden = visible !== 0

    this.dispatch("filtered", { detail: { visible } })
  }

  clear() {
    this.inputTarget.value = ""
    this.filter()
    this.inputTarget.focus()
  }
}
