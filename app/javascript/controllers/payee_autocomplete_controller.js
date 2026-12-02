import { Controller } from "@hotwired/stimulus"

// Fuzzy-matched payee suggestions below the Payee field, backed by
// JournalTransactionsController#payee_suggestions (reuses the same
// Levenshtein/substring matching as the transaction list's search box).
export default class extends Controller {
  static targets = ["input", "list"]
  static values = { url: String }

  connect() {
    this.debounceTimer = null
    this.activeIndex = -1
  }

  disconnect() {
    clearTimeout(this.debounceTimer)
  }

  search() {
    clearTimeout(this.debounceTimer)
    const query = this.inputTarget.value.trim()

    if (!query) {
      this.hide()
      return
    }

    this.debounceTimer = setTimeout(() => this.fetchSuggestions(query), 200)
  }

  async fetchSuggestions(query) {
    const response = await fetch(`${this.urlValue}?q=${encodeURIComponent(query)}`, {
      headers: { Accept: "application/json" }
    })
    if (!response.ok) return

    const payees = await response.json()
    this.render(payees)
  }

  render(payees) {
    this.activeIndex = -1

    if (payees.length === 0) {
      this.hide()
      return
    }

    this.listTarget.innerHTML = payees.map((payee) =>
      `<li class="px-3 py-2 hover:bg-blue-100 cursor-pointer" data-action="mousedown->payee-autocomplete#select">${this.escape(payee)}</li>`
    ).join("")
    this.listTarget.classList.remove("hidden")
  }

  select(event) {
    this.inputTarget.value = event.target.textContent
    this.hide()
  }

  // Enter picks the arrow-highlighted suggestion, or the top one if the
  // user hasn't arrowed to one yet. Does nothing (letting Enter fall
  // through to submit the form, as usual) when no suggestions are shown.
  selectActive(event) {
    const items = this.itemTargets()
    if (items.length === 0 || this.listTarget.classList.contains("hidden")) return

    event.preventDefault()
    const item = items[this.activeIndex] ?? items[0]
    this.inputTarget.value = item.textContent
    this.hide()
  }

  moveNext(event) {
    this.move(event, 1)
  }

  movePrevious(event) {
    this.move(event, -1)
  }

  // Wraps around both ends so repeated ArrowDown/ArrowUp cycles through
  // the whole list rather than stopping dead at either edge.
  move(event, delta) {
    const items = this.itemTargets()
    if (items.length === 0 || this.listTarget.classList.contains("hidden")) return

    event.preventDefault()
    this.activeIndex = (this.activeIndex + delta + items.length) % items.length
    this.highlightActive(items)
  }

  itemTargets() {
    return Array.from(this.listTarget.querySelectorAll("li"))
  }

  highlightActive(items) {
    items.forEach((item, index) => item.classList.toggle("bg-blue-100", index === this.activeIndex))
  }

  // mousedown (not blur) fires first so a click can still register; this
  // just handles tabbing/clicking away from the field entirely.
  hide() {
    this.listTarget.classList.add("hidden")
    this.listTarget.innerHTML = ""
  }

  // Escape closes the suggestion list only — stopped here so it doesn't
  // also bubble up to the journal form's window-level Escape-to-Cancel
  // binding, which would abandon the whole form on the same press.
  closeOnEscape(event) {
    if (this.listTarget.classList.contains("hidden")) return

    event.stopPropagation()
    this.hide()
  }

  escape(text) {
    const div = document.createElement("div")
    div.textContent = text
    return div.innerHTML
  }
}
