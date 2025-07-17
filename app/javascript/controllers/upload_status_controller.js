import { Controller } from "@hotwired/stimulus";
import { DirectUpload } from "@rails/activestorage";

import { McCard } from "@mds-components";


export default class extends Controller {

  create(directUpload, error) {
    const fileUpload = document.createElement("mc-card");
    const thumb = document.createElement("div");
    const status = document.createElement("div");

    const statusMsg = `Status: ${error || 'succeeded'}`;
    status.textContent = statusMsg;

    thumb.className = "upload-review-thumbnail";
    thumb.textContent = "Preview";

    fileUpload.id = `upload_${directUpload.id}`;
    fileUpload.className = "upload";

    fileUpload.textContent = `Filename: ${directUpload.file.name}`;

    fileUpload.appendChild(thumb);
    fileUpload.appendChild(status);
    this.element.appendChild(fileUpload);
  }
}
