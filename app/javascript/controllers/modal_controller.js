import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["open", "modal", "close"];

  open() {
    this.modalTarget.style.display = "block";
  }

  close() {
    this.modalTarget.style.display = "none";
  }
}
