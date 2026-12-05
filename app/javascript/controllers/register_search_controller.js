import { Controller } from "@hotwired/stimulus"

// One button does double duty as "Search" and "Clear" so the register's
// filter row never needs a second element next to it once a search is
// active — that used to wrap onto its own line. The "Clear" state renders
// server-side (see entries/index.html.erb); this controller only tears it
// down client-side once the user starts typing, since editing the term
// means a new search, not canceling the old one.
export default class extends Controller {
  static targets = ["button"]
  static values = { active: Boolean, clearUrl: String }

  input() {
    if (!this.activeValue) return

    this.activeValue = false
    this.buttonTarget.textContent = "Search"
    this.buttonTarget.classList.remove("border", "border-gray-300", "text-gray-700", "hover:bg-gray-50")
    this.buttonTarget.classList.add("bg-blue-500", "text-white", "hover:bg-blue-600")
  }

  click(event) {
    if (!this.activeValue) return

    event.preventDefault()
    Turbo.visit(this.clearUrlValue)
  }
}
