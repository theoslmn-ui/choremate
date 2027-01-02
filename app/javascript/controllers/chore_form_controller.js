import { Controller } from "@hotwired/stimulus"

// The add and edit chore form: keeps the picture, "week/weeks" and the summary in step with
// what's filled in, and runs the suggestion, - and +, and Today/Tomorrow buttons.
export default class extends Controller {
  static targets = ["name", "picture", "iconButton", "icons", "every", "unit", "date", "summary", "weekday",
    "library", "search", "category", "noResults"]
  static values = { pictures: Array, nextDue: String, today: String }

  connect() {
    this.daysAtFirst = this.days().join()
    this.refresh()
  }

  refresh() {
    const every = Math.max(parseInt(this.everyTarget.value) || 1, 1)
    const repeat = this.element.querySelector("[name=repeats_param]:checked").value

    const icon = this.element.querySelector("[name=icon_param]:checked")?.value

    this.pictureTarget.textContent = icon || this.pictureFor(this.nameTarget.value)

    if (repeat === "as_needed") return

    this.unitTarget.textContent = every === 1 ? repeat : `${repeat}s`

    const days = repeat === "week" ? this.days() : []
    const howOften = this.howOften(every, repeat, days)
    const date = this.nextDueValue ? this.movedDueDate(days) : this.firstDay(this.hasDateTarget && this.dateTarget.value, days)

    if (date) {
      const day = this.toDate(date).toLocaleDateString("en-US", { weekday: "long", month: "long", day: "numeric" })
      this.summaryTarget.textContent = this.nextDueValue ? `${howOften}. Next due ${day}.` : `${howOften}, starting ${day}.`
    } else {
      this.summaryTarget.textContent = "Pick the day it's first due."
    }
  }

  toggleIcons() {
    this.iconsTarget.hidden = !this.iconsTarget.hidden
    this.iconButtonTarget.setAttribute("aria-expanded", !this.iconsTarget.hidden)
  }

  // Close after a tap. Arrow keys also "click" a radio button, but with a detail of 0, and
  // closing then would stop people from looking through the icons with them.
  iconPicked(event) {
    if (event.target.name === "icon_param" && event.detail > 0) {
      this.toggleIcons()
      this.iconButtonTarget.focus()
    }
  }

  suggest(event) {
    const { name, icon, repeat, every } = event.currentTarget.dataset

    // Leave the icon on Auto if it would guess the same one, so it keeps following the name.
    const pick = this.pictureFor(name) === icon ? "" : icon

    this.nameTarget.value = name
    this.element.querySelector(`[name=icon_param][value="${pick}"]`).checked = true
    this.element.querySelector(`[name=repeats_param][value=${repeat}]`).checked = true
    this.everyTarget.value = every
    this.refresh()
    this.libraryTarget.close()
  }

  less() {
    this.everyTarget.value = Math.max((parseInt(this.everyTarget.value) || 1) - 1, 1)
    this.refresh()
  }

  more() {
    this.everyTarget.value = (parseInt(this.everyTarget.value) || 1) + 1
    this.refresh()
  }

  pickDate(event) {
    this.dateTarget.value = event.currentTarget.dataset.date
    this.dateChanged()
    this.refresh()
  }

  // With one day of the week (or none) picked, it follows the date.
  dateChanged() {
    if (this.dateTarget.value && this.days().length <= 1) {
      const day = this.toDate(this.dateTarget.value).getDay()
      this.weekdayTargets.forEach((box) => { box.checked = Number(box.value) === day })
    }
  }

  // The library

  openLibrary() {
    this.searchTarget.value = ""
    this.searchLibrary()
    this.libraryTarget.showModal()
    this.libraryTarget.scrollTop = 0
  }

  closeLibrary() {
    this.libraryTarget.close()
  }

  searchLibrary() {
    const words = this.searchTarget.value.trim().toLowerCase()

    // Searching for a category's name shows all of it.
    this.categoryTargets.forEach((category) => {
      const all = category.querySelector("h3").textContent.toLowerCase().includes(words)
      const rows = [...category.querySelectorAll("[data-name]")]

      rows.forEach((row) => { row.hidden = !all && !row.dataset.name.toLowerCase().includes(words) })
      category.hidden = rows.every((row) => row.hidden)
    })

    this.noResultsTarget.hidden = this.categoryTargets.some((category) => !category.hidden)
  }

  // Days and dates. The server works these out too when it saves (see chore.rb).

  days() {
    return this.weekdayTargets.filter((box) => box.checked).map((box) => Number(box.value))
  }

  // Noon, so the time zone can't push it onto another day.
  toDate(text) {
    return new Date(`${text}T12:00`)
  }

  toText(date) {
    const two = (number) => String(number).padStart(2, "0")
    return `${date.getFullYear()}-${two(date.getMonth() + 1)}-${two(date.getDate())}`
  }

  howOften(every, repeat, days) {
    if (days.length === 0) return every === 1 ? `Every ${repeat}` : `Every ${every} ${repeat}s`
    if (days.length === 7 && every === 1) return "Every day"

    // January 3, 2027 is a Sunday.
    const names = days.map((day) => new Date(2027, 0, 3 + day).toLocaleDateString("en-US", { weekday: days.length > 2 ? "short" : "long" }))
    const list = new Intl.ListFormat("en-US").format(names)

    return every === 1 ? `Every ${list}` : `Every ${every} weeks on ${list}`
  }

  // The date, or the first picked weekday after it.
  firstDay(text, days) {
    if (!text || days.length === 0) return text

    const date = this.toDate(text)
    while (!days.includes(date.getDay())) date.setDate(date.getDate() + 1)
    return this.toText(date)
  }

  // On the edit page: where the next due date goes if the days were changed.
  movedDueDate(days) {
    if (days.length === 0 || days.join() === this.daysAtFirst || this.nextDueValue < this.todayValue) return this.nextDueValue

    const sunday = this.toDate(this.nextDueValue)
    sunday.setDate(sunday.getDate() - sunday.getDay())
    const from = this.toText(sunday)

    return this.firstDay(from > this.todayValue ? from : this.todayValue, days)
  }

  // Guesses like chore_emoji in application_helper.rb.
  pictureFor(name) {
    const match = this.picturesValue.find(([words]) => new RegExp(words).test(name.toLowerCase()))
    return match ? match[1] : "✨"
  }
}
