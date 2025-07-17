import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["row-selector"];
  static values = {
    id: String,
    type: String
  };

  static outlets = [ "input-container" ];

  select() {
    const selectedClassName = 'mds_table__row--selected';
    const row = this.element;

    if (row.classList.contains(selectedClassName)) {
      row.classList.remove(selectedClassName);
      this.inputContainerOutlets.forEach(container => {
        container.remove(this.rowId());
      });
    } else {
      row.classList.add(selectedClassName);
      this.inputContainerOutlets.forEach(container => {
        container.add(this.rowId());
      });
    }
  }

  rowId() {
    return this.typeValue.concat("_").concat(this.idValue);
  }
}
