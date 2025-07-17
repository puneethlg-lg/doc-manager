import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["trigger"];
  static outlets = ["modal"];

  trigger() {
    let modal = this.modalOutlet;

    modal.open();
  }
}
