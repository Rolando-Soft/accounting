import { Controller } from "@hotwired/stimulus"

// Lives on the budget grid's <table>: totals every amount input by month
// into Income / Expense / Debt payments / Savings, and shows what's left to
// allocate (income − expense − debt payments − savings) per month plus a grand total. Reacts
// to any bubbling `input` event, including the ones the row's Fill button
// dispatches.
export default class extends Controller {
  static targets = ["cell", "status"]

  connect() {
    this.recompute()
  }

  recompute() {
    const sums = { income: {}, expense: {}, liability: {}, asset: {} }
    this.element.querySelectorAll("input[data-budget-type]").forEach((input) => {
      const number = parseFloat(input.value.replace(/,/g, ""))
      if (isNaN(number)) return
      const bucket = sums[input.dataset.budgetType]
      bucket[input.dataset.budgetMonth] = (bucket[input.dataset.budgetMonth] || 0) + number
    })

    const months = [...Array(12).keys()].map((i) => String(i + 1))
    const value = (kind, month) => {
      if (kind === "net") return value("income", month) - value("expense", month) - value("liability", month) - value("asset", month)
      if (month === "total") return months.reduce((sum, m) => sum + (sums[kind][m] || 0), 0)
      return sums[kind][month] || 0
    }
    const anyEntered = months.some((m) => ["income", "expense", "liability", "asset"].some((kind) => value(kind, m) !== 0))

    this.cellTargets.forEach((cell) => {
      const { kind, month } = cell.dataset
      const amount = kind === "net" && month === "total"
        ? months.reduce((sum, m) => sum + value("net", m), 0)
        : value(kind, month)
      cell.textContent = kind !== "net" && amount === 0
        ? "—"
        : amount.toLocaleString("en-US", { style: "currency", currency: "USD" })
      cell.classList.remove("text-gray-400", "text-red-600", "text-green-600")
      if (kind === "net") {
        cell.classList.add(!anyEntered ? "text-gray-400" : amount < 0 ? "text-red-600" : "text-green-600")
      } else if (amount === 0) {
        cell.classList.add("text-gray-400")
      }
    })

    const overAllocated = months.some((m) => value("net", m) < 0)
    this.statusTargets.forEach((el) => {
      el.textContent = overAllocated ? "Over-allocated in at least one month" : ""
    })
  }
}
