import { Controller } from "@hotwired/stimulus"

// Lets Escape anywhere on the page act like clicking the form's own
// Cancel link — same behavior the journal transaction form gives via
// JournalFormController#cancel, pulled out standalone for forms (like the
// account form) that don't need the rest of that controller's targets.
export default class extends Controller {
  static targets = ["link"]

  cancel(event) {
    event.preventDefault()
    this.linkTarget.click()
  }
}
