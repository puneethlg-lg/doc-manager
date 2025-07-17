import { Controller } from "@hotwired/stimulus";

export default class extends Controller {

  add(rowId) {
    let vals = this.element.value;

    let index = vals.indexOf(rowId);
    if (index == -1) {
      let newVals = vals;
      if (vals !== "") {
        newVals = newVals.concat(",");
      }
      newVals = newVals.concat(rowId);
      this.element.value = newVals;
    }
  }

  remove(rowId) {
    let vals = this.element.value;

    let index = vals.indexOf(rowId);
    if (index !== -1) {
      let newVals = vals.replace(`${rowId}`, "").split(",").filter(n => n).join(",");
      this.element.value = newVals;
    }
   }
}
