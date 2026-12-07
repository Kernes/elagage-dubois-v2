import { Controller } from "@hotwired/stimulus"

const SCRIPT_URL = "https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit"
let turnstileLoader

function loadTurnstile() {
  turnstileLoader ||= new Promise((resolve, reject) => {
    if (window.turnstile) return resolve(window.turnstile)

    const script = document.createElement("script")
    script.src = SCRIPT_URL
    script.async = true
    script.onload = () => resolve(window.turnstile)
    script.onerror = () => {
      turnstileLoader = null
      reject(new Error("Turnstile script failed to load"))
    }
    document.head.appendChild(script)
  })
  return turnstileLoader
}

export default class extends Controller {
  static values = { siteKey: String }

  async connect() {
    const turnstile = await loadTurnstile()
    if (!this.element.isConnected) return

    this.widgetId = turnstile.render(this.element, {
      sitekey: this.siteKeyValue,
      appearance: "interaction-only",
      language: "fr"
    })
  }

  disconnect() {
    if (this.widgetId !== undefined) window.turnstile?.remove(this.widgetId)
    this.widgetId = undefined
  }
}
