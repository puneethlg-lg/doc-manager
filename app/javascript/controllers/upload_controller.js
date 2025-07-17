import { Controller } from "@hotwired/stimulus";
import { DirectUpload } from "@rails/activestorage";

class Upload {
  constructor(file, path) {
    this.directUpload = new DirectUpload(file, "/rails/active_storage/direct_uploads", this);
    this.path = path;
    this.file = file;
    this.error = null;
  }

  process() {
    this.directUpload.create((error, blob) => {
      if (error) {
        console.log(error);
        this.error = error;
      } else {

        const postData = JSON.stringify({ 'doc': { 'blob_id': blob.signed_id, 'path': this.path} } );
        const blobInput = document.getElementById("metadata-tab-ids-container");

        let existing_ids = blobInput.value

        if (existing_ids !== "") {
          existing_ids = existing_ids.concat(",")
        }
        blobInput.value = existing_ids.concat(blob.signed_id);
      }
    });
  }

  directUploadWillStoreFileWithXHR(request) {
    request.upload.addEventListener("progress", (event) => this.updateProgress(event));
  }

  updateProgress(event) {
    const percentage = (event.loaded / event.total) * 100;
    const progressBar = document.querySelector(`#upload_${this.directUpload.id} .progress-bar`);
    const progressPercent = document.querySelector(`#upload_${this.directUpload.id} .progress-bar .progress-percent`);

    progressBar.style.width = `${percentage}%`;
    progressPercent.textContent = `${percentage}%`;

    if (percentage == 100) {
      let status = document.getElementById(`upload_status_${this.directUpload.id}`);
      status.textContent = "Status: Succeeded";
    }
  }
}

export default class extends Controller {
  static targets = ["fileInput"];
  static values = {
    path: String
  }


  connect() {
    this.element.addEventListener("dragover", this.preventDragDefaults);
    this.element.addEventListener("dragenter", this.preventDragDefaults);
  }

  disconnect() {
    this.element.removeEventListener("dragover", this.preventDragDefaults);
    this.element.removeEventListener("dragenter", this.preventDragDefaults);
  }

  preventDragDefaults(e) {
    e.preventDefault();
    e.stopPropagation();
  }

  trigger() {
    this.fileInputTarget.click();
  }

  sanitizedFileType(type) {
    if (type.includes("image")) {
      return("image");
    } else if (type.includes("pdf")) {
      return("pdf");
    } else if (type.includes("csv")) {
      return("csv");
    } else if (type.includes("spreadsheet")) {
      return("spreadsheet");
    } else {
      return("unknown");
    }
  }

  fileIcon(type) {
    let sanitized = this.sanitizedFileType(type);

    let mapping = {
      "image": "mi-image",
      "pdf": "mi-file-pdf",
      "csv": "mi-file-csv",
      "spreadsheet": "mi-file-excel",
      "unknown": "mi-file-other"
    }

    return(mapping[sanitized]);
  }

  insertUploadProgress(upl) {
    const fileType = upl.file.type;
    const directUpload = upl.directUpload;
    const fileUpload = document.createElement("mc-card");


    const thumb = document.createElement("div");
    const status = document.createElement("div");
    const icon = document.createElement("span");
    icon.className= `mi-20px ${this.fileIcon(fileType)}`;

    const statusId = `upload_status_${directUpload.id}`;
    const statusMsg = `Status: ${upl.error || 'uploading...'}`;
    status.textContent = statusMsg;
    status.id = statusId;

    thumb.className = "upload-review-thumbnail";

    thumb.appendChild(icon);

    fileUpload.id = `upload_${directUpload.id}`;
    fileUpload.className = "upload";

    const fileUploadText = document.createElement("p");

    fileUploadText.textContent = `Filename: ${directUpload.file.name}`;

    const progressBar = document.createElement("div");
    progressBar.className = "progress-bar"
    progressBar.style.width = "1%";

    const progressBarPercent = document.createElement("p");
    progressBarPercent.className = "progress-percent";
    progressBar.appendChild(progressBarPercent);

    fileUpload.appendChild(fileUploadText);
    fileUpload.appendChild(thumb);
    fileUpload.appendChild(status);
    fileUpload.appendChild(progressBar);

    const progressContainer = document.getElementById("uploads-progress-container");
    progressContainer.appendChild(fileUpload);
  }

  acceptFiles(event) {
    event.preventDefault();
    const files = event.dataTransfer ? event.dataTransfer.files : event.target.files;
    [...files].forEach((f) => {
      let upl = new Upload(f, this.pathValue);
      upl.process();
      this.insertUploadProgress(upl);
    });
  }

  hideUploadButton() {
    const uploadButton = document.getElementById("upload-area");
    if (uploadButton) {
      uploadButton.style.display = "none";
    }
  }


  triggerFileInput() {
    this.fileInputTarget.click()
  }
}
