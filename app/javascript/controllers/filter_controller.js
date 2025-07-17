import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { param: String }

  change(event) {
    const param = event.target.dataset.filterParam
    const paramValue = event.target.value

    const url = new URL(window.location.href)
    if (paramValue) {
      url.searchParams.set(param, paramValue)
    } else {
      url.searchParams.delete(param)
    }

    Turbo.visit(url.toString())
  }
}
