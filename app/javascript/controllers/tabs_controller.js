import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static values = {
    ids: Array
  }

  select() {
    event.preventDefault();

    let selected = event.currentTarget.dataset["tabId"];

    for (let i = 0; i < this.idsValue.length; i++) {
      let elem = document.getElementById(this.idsValue[i]);
      elem.style.display = "none";
    }

    let tab = document.getElementById(selected);
    tab.style.display = "block";
  }
}
