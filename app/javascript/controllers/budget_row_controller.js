import { Controller } from "@hotwired/stimulus"

// One account's row in the budget grid: keeps the row's Total in sync as
// months are typed, and "Fill" copies the first month's amount across the
// other eleven (the quick way to enter a flat monthly amount).
export default class extends Controller {
  static targets = ["month", "total"]

  connect() {
    this.recompute()
  }

  fill() {
    const value = this.monthTargets[0].value
    // Dispatch input so the row total and the grid's summary both update.
    this.monthTargets.slice(1).forEach((input) => {
      input.value = value
      input.dispatchEvent(new Event("input", { bubbles: true }))
    })
  }

  recompute() {
    const total = this.monthTargets.reduce((sum, input) => {
      const number = parseFloat(input.value.replace(/,/g, ""))
      return sum + (isNaN(number) ? 0 : number)
    }, 0)
    this.totalTarget.textContent = total === 0 ? "—" : total.toLocaleString("en-US", { style: "currency", currency: "USD" })
    this.totalTarget.classList.toggle("text-gray-400", total === 0)
  }
}
