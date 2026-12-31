import { Controller } from "@hotwired/stimulus"

// Turns phone notifications on and off (the "ChoreMate on your phone" card).
//
// Shows one of the "state" targets, depending on what this device can do:
//   install     - an iPhone/iPad in Safari: notifications need the Home Screen app first
//   off / on    - ready to turn on / already on
//   blocked     - notifications were refused, which only the phone's settings can undo
//   unsupported - this browser can't show notifications
export default class extends Controller {
  static targets = ["state", "error", "button"]
  static values = { publicKey: String, registered: Boolean }

  async connect() {
    this.show(await this.currentState())
  }

  async currentState() {
    const supported = "serviceWorker" in navigator && "PushManager" in window && "Notification" in window

    if (!supported) return this.isAppleMobile() && !this.isInstalled() ? "install" : "unsupported"
    if (Notification.permission === "denied") return "blocked"

    const registration = await navigator.serviceWorker.getRegistration("/")
    const subscription = registration && await registration.pushManager.getSubscription()

    return subscription && this.registeredValue ? "on" : "off"
  }

  async turnOn() {
    await this.attempt(async () => {
      // iPhones only allow this question straight after a tap, so ask before anything else.
      const permission = await Notification.requestPermission()
      if (permission === "denied") return this.show("blocked")
      if (permission !== "granted") return

      await navigator.serviceWorker.register("/service-worker.js", { scope: "/" })
      const registration = await navigator.serviceWorker.ready

      // Start fresh, in case an old subscription was made with a different key.
      const old = await registration.pushManager.getSubscription()
      if (old) await old.unsubscribe()

      const subscription = await registration.pushManager.subscribe({
        userVisibleOnly: true,
        applicationServerKey: this.publicKeyBytes()
      })
      const { endpoint, keys } = subscription.toJSON()

      await this.post("/insert_push_subscription", {
        endpoint_param: endpoint,
        p256dh_key_param: keys.p256dh,
        auth_key_param: keys.auth
      })

      this.registeredValue = true
      this.show("on")
    })
  }

  async turnOff() {
    await this.attempt(async () => {
      await this.post("/delete_push_subscription", {})

      const registration = await navigator.serviceWorker.getRegistration("/")
      const subscription = registration && await registration.pushManager.getSubscription()
      if (subscription) await subscription.unsubscribe()

      this.registeredValue = false
      this.show("off")
    })
  }

  // Run something with the buttons disabled, and say so if it goes wrong.
  async attempt(action) {
    this.errorTarget.hidden = true
    this.buttonTargets.forEach((button) => { button.disabled = true })

    try {
      await action()
    } catch (error) {
      console.error(error)
      this.errorTarget.hidden = false
    } finally {
      this.buttonTargets.forEach((button) => { button.disabled = false })
    }
  }

  async post(path, fields) {
    const response = await fetch(path, {
      method: "POST",
      headers: { "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content || "" },
      body: new URLSearchParams(fields)
    })
    // Signed out in the meantime? That redirects to the sign-in page, which isn't a success.
    if (!response.ok || response.redirected) throw new Error(`${path} answered ${response.status}`)
  }

  show(state) {
    this.stateTargets.forEach((element) => { element.hidden = element.dataset.state !== state })
  }

  isInstalled() {
    return navigator.standalone === true || window.matchMedia("(display-mode: standalone)").matches
  }

  isAppleMobile() {
    // iPads say they're Macs, but Macs don't have touch screens.
    return /iPhone|iPad|iPod/.test(navigator.userAgent) ||
      (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1)
  }

  publicKeyBytes() {
    const base64 = this.publicKeyValue.replace(/-/g, "+").replace(/_/g, "/")
    return Uint8Array.from(atob(base64), (character) => character.charCodeAt(0))
  }
}
