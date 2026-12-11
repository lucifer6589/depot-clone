import { Controller } from "@hotwired/stimulus"

// This controller makes Turbo Drive visible on the page.
//
// window is NOT reset by a Turbo visit, because only the <body> is replaced.
// So this counter increases on every Turbo visit.
//
// A full page reload (data-turbo="false") creates a new JavaScript window,
// so the counter starts again at 1.
export default class extends Controller {
  static targets = ["count", "events"]

  connect() {
    window.turboDriveVisitCount = (window.turboDriveVisitCount || 0) + 1
    this.countTarget.textContent = window.turboDriveVisitCount

    window.turboDriveEvents ||= []
    this.renderEvents()

    this.onTurboEvent = (event) => {
      const url = event.detail?.url ? ` — ${event.detail.url}` : ""
      window.turboDriveEvents.push(`${event.type}${url}`)
      window.turboDriveEvents = window.turboDriveEvents.slice(-10)
      this.renderEvents()
    }

    this.eventNames = [
      "turbo:before-visit",
      "turbo:visit",
      "turbo:before-cache",
      "turbo:before-render",
      "turbo:render",
      "turbo:load"
    ]

    this.eventNames.forEach((name) => {
      document.addEventListener(name, this.onTurboEvent)
    })
  }

  disconnect() {
    this.eventNames?.forEach((name) => {
      document.removeEventListener(name, this.onTurboEvent)
    })
  }

  renderEvents() {
    if (!this.hasEventsTarget) return

    const events = window.turboDriveEvents || []
    this.eventsTarget.replaceChildren()

    if (events.length === 0) {
      const item = document.createElement("li")
      item.textContent = "No Turbo events yet."
      item.className = "text-gray-500"
      this.eventsTarget.appendChild(item)
      return
    }

    events.forEach((eventName) => {
      const item = document.createElement("li")
      item.textContent = eventName
      this.eventsTarget.appendChild(item)
    })
  }
}
