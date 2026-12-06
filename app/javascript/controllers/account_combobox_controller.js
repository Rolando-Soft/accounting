import { Controller } from "@hotwired/stimulus"

// Turns a plain <select> of accounts into a fuzzy-searchable combobox:
// type to filter (substring or close Levenshtein match, same idea as the
// payee search), click/Enter to choose. The <select> itself stays in the
// DOM (hidden) and keeps driving real form submission and any existing
// onchange behavior — only how the user picks a value changes.
export default class extends Controller {
  static targets = ["select", "input", "list"]
  // Opt-in: only the register's title-as-switcher usage wants the input
  // sized to its own text. Elsewhere (e.g. a journal transaction line) the
  // input fills a fixed grid column, and an inline style.width here would
  // override that and break the row's alignment with its siblings.
  static values = { autosize: Boolean }

  connect() {
    // The blank option (e.g. "All accounts", "None (top-level)") stays in
    // the list so there's a way back to it once something else is picked.
    this.options = Array.from(this.selectTarget.options)
      .map((option) => ({ value: option.value, label: option.text }))
    this.activeIndex = -1

    this.syncInputFromSelect()
    this.handleOutsideClick = (event) => {
      if (!this.element.contains(event.target)) this.hide()
    }
    document.addEventListener("click", this.handleOutsideClick)
  }

  disconnect() {
    document.removeEventListener("click", this.handleOutsideClick)
  }

  syncInputFromSelect() {
    const selected = this.selectTarget.options[this.selectTarget.selectedIndex]
    this.inputTarget.value = selected && selected.value ? selected.text : ""
    this.sizeToContent()
  }

  // Selects the existing text on focus so typing to search immediately
  // replaces it, instead of the user having to clear it manually first.
  open() {
    this.inputTarget.select()
    this.render(this.options)
  }

  search() {
    const query = this.inputTarget.value.trim()
    this.render(query ? this.options.filter((option) => this.fuzzyMatch(query, option.label)) : this.options)
    this.sizeToContent()
  }

  // Resizes the input to fit its own text (or placeholder, while empty),
  // measured with the input's real computed font. A plain fixed CSS width
  // either clips a long account name or — when used as the register's
  // title, where the box has no border at rest — leaves an odd gap before
  // the dropdown caret for a short one.
  sizeToContent() {
    if (!this.autosizeValue) return

    const canvas = this.measureCanvas || (this.measureCanvas = document.createElement("canvas"))
    const context = canvas.getContext("2d")
    const style = getComputedStyle(this.inputTarget)
    context.font = `${style.fontWeight} ${style.fontSize} ${style.fontFamily}`
    const text = this.inputTarget.value || this.inputTarget.placeholder
    this.inputTarget.style.width = `${Math.ceil(context.measureText(text).width) + 24}px`
  }

  // Enter picks the arrow-highlighted option, or the top match if the
  // user hasn't arrowed to one yet. Does nothing (letting Enter fall
  // through to its normal behavior, e.g. submitting the form) when the
  // dropdown isn't actually open or has no matches.
  selectActive(event) {
    const items = this.itemTargets()
    if (items.length === 0 || this.listTarget.classList.contains("hidden")) return

    event.preventDefault()
    const item = items[this.activeIndex] ?? items[0]
    this.apply(item.dataset.value, item.textContent)
  }

  select(event) {
    this.apply(event.target.dataset.value, event.target.textContent)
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
    return Array.from(this.listTarget.querySelectorAll("li[data-value]"))
  }

  highlightActive(items) {
    items.forEach((item, index) => item.classList.toggle("bg-blue-100", index === this.activeIndex))
  }

  apply(value, label) {
    const option = this.options.find((o) => o.value === value)
    if (!option) return

    this.selectTarget.value = option.value
    this.selectTarget.dispatchEvent(new Event("change", { bubbles: true }))
    this.inputTarget.value = label
    this.hide()
    this.sizeToContent()
  }

  close() {
    this.hide()
    this.syncInputFromSelect()
  }

  // Escape closes the dropdown only — it must not also bubble up to the
  // journal form's window-level Escape-to-Cancel binding, or a single
  // press would both close this and abandon the whole form. Only stop
  // the event when there was actually a dropdown open to close, or a
  // second press (dropdown already closed, input still focused) could
  // never reach that outer binding at all.
  closeOnEscape(event) {
    if (this.listTarget.classList.contains("hidden")) return

    event.stopPropagation()
    this.close()
  }

  render(options) {
    this.activeIndex = -1
    this.listTarget.innerHTML = options.length === 0
      ? `<li class="px-3 py-2 text-gray-500">No matches</li>`
      : options.map((option) =>
          `<li class="px-3 py-2 hover:bg-blue-100 cursor-pointer" data-value="${option.value}" data-action="mousedown->account-combobox#select">${this.escape(option.label)}</li>`
        ).join("")
    this.listTarget.classList.remove("hidden")
  }

  hide() {
    this.listTarget.classList.add("hidden")
  }

  // Substring match against the whole label, or a close match (typo
  // tolerant) against any individual word in it — a plain whole-label
  // Levenshtein comparison falls apart on multi-word labels like "Credit
  // Card" when the user has only typed part of one word.
  fuzzyMatch(query, label) {
    const q = query.toLowerCase()
    const l = label.toLowerCase()
    if (l.includes(q)) return true

    const maxDistance = q.length <= 4 ? 1 : q.length <= 8 ? 2 : 3
    return l.split(/\s+/).some((word) => word.startsWith(q) || this.levenshtein(q, word) <= maxDistance)
  }

  levenshtein(a, b) {
    const costs = []
    for (let i = 0; i <= b.length; i++) costs[i] = i
    for (let i = 1; i <= a.length; i++) {
      let previous = costs[0]
      costs[0] = i
      for (let j = 1; j <= b.length; j++) {
        const current = costs[j]
        costs[j] = a[i - 1] === b[j - 1] ? previous : Math.min(costs[j] + 1, costs[j - 1] + 1, previous + 1)
        previous = current
      }
    }
    return costs[b.length]
  }

  escape(text) {
    const div = document.createElement("div")
    div.textContent = text
    return div.innerHTML
  }
}
