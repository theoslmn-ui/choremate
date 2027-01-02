import { Controller } from "@hotwired/stimulus"

// The add and edit chore form: keeps the picture, "week/weeks" and the summary in step with
// what's filled in, and runs the suggestion, - and +, and Today/Tomorrow buttons.
export default class extends Controller {
  static targets = ["name", "picture", "every", "unit", "date", "summary"]
  static values = { pictures: Array, nextDue: String }

  connect() {
    this.refresh()
  }

  refresh() {
    const every = Math.max(parseInt(this.everyTarget.value) || 1, 1)
    const repeat = this.element.querySelector("[name=repeats_param]:checked").value

    this.pictureTarget.textContent = this.pictureFor(this.nameTarget.value)

    if (repeat === "as_needed") return

    this.unitTarget.textContent = every === 1 ? repeat : `${repeat}s`

    const howOften = every === 1 ? `Every ${repeat}` : `Every ${every} ${repeat}s`
    const date = this.nextDueValue || (this.hasDateTarget && this.dateTarget.value)

    if (date) {
      // Noon, so the time zone can't push it onto another day.
      const day = new Date(`${date}T12:00`).toLocaleDateString("en-US", { weekday: "long", month: "long", day: "numeric" })
      this.summaryTarget.textContent = this.nextDueValue ? `${howOften}. Next due ${day}.` : `${howOften}, starting ${day}.`
    } else {
      this.summaryTarget.textContent = "Pick the day it's first due."
    }
  }

  suggest(event) {
    this.nameTarget.value = event.currentTarget.dataset.name
    this.element.querySelector(`[name=repeats_param][value=${event.currentTarget.dataset.repeat}]`).checked = true
    this.everyTarget.value = 1
    this.refresh()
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
    this.refresh()
  }

  // The same list as chore_emoji in application_helper.rb.
  pictureFor(name) {
    const match = this.picturesValue.find(([words]) => new RegExp(words).test(name.toLowerCase()))
    return match ? match[1] : "✨"
  }
}
