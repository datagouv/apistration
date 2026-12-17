document.addEventListener("turbo:load", function () {
  window.Stimulus.register(
    "upload-progress",
    class extends window.StimulusController {
      static values = {
        label: { type: String, default: "Envoi du fichier" },
        sendingMessage: { type: String, default: "Envoi en cours" },
        processingMessage: { type: String, default: "Fichier envoyé, traitement en cours…" },
        tooLargeMessage: { type: String, default: "Fichier trop volumineux : le serveur l’a refusé." },
        failedMessage: { type: String, default: "L’envoi a échoué. Vérifiez votre connexion et réessayez." },
      };

      connect() {
        this.resetBeforeCache = () => this.reset();
        document.addEventListener("turbo:before-cache", this.resetBeforeCache);
      }

      disconnect() {
        document.removeEventListener("turbo:before-cache", this.resetBeforeCache);
        this.request?.abort();
        this.removeBar();
        window.removeEventListener("beforeunload", this.warnBeforeLeaving);
      }

      submit(event) {
        if (!window.Turbo || !this.hasSelectedFile()) {
          return;
        }

        event.preventDefault();
        event.stopPropagation();
        this.submitter = event.submitter;
        this.send(new FormData(this.element, event.submitter));
      }

      hasSelectedFile() {
        return Array.from(this.element.querySelectorAll("input[type=file]")).some((input) => input.files.length > 0);
      }

      send(formData) {
        this.clearError();
        this.showBar();
        this.disableSubmitter();
        window.addEventListener("beforeunload", this.warnBeforeLeaving);

        this.request = new XMLHttpRequest();
        this.request.open(this.element.method, this.element.action);
        this.request.setRequestHeader("Accept", "text/html, application/xhtml+xml");
        this.request.upload.addEventListener("progress", (event) => this.progress(event));
        this.request.upload.addEventListener("load", () => this.processing());
        this.request.addEventListener("load", () => this.loaded());
        this.request.addEventListener("error", () => this.fail(this.failedMessageValue));
        this.request.addEventListener("timeout", () => this.fail(this.failedMessageValue));
        this.request.send(formData);
      }

      progress(event) {
        if (!event.lengthComputable) {
          return;
        }

        const percent = Math.floor((event.loaded / event.total) * 100);
        this.bar.setAttribute("aria-valuenow", percent);
        this.bar.setAttribute("aria-valuetext", `${this.sendingMessageValue} : ${percent} %`);
        this.indicator.style.width = `${percent}%`;
        this.setSubmitterLabel(`${this.sendingMessageValue} (${percent} %)`);
        this.announceEveryQuarter(percent);
      }

      announceEveryQuarter(percent) {
        const quarter = Math.floor(percent / 25) * 25;

        if (quarter > (this.announcedQuarter ?? 0) && quarter < 100) {
          this.announcedQuarter = quarter;
          this.announce(`${this.sendingMessageValue} : ${quarter} %`);
        }
      }

      processing() {
        this.bar.classList.add("upload-progress--processing");
        this.bar.removeAttribute("aria-valuenow");
        this.bar.setAttribute("aria-valuetext", this.processingMessageValue);
        this.indicator.style.width = "";
        this.setSubmitterLabel(this.processingMessageValue);
        this.announce(this.processingMessageValue);
      }

      loaded() {
        const status = this.request.status;

        if (status === 413) {
          this.fail(this.tooLargeMessageValue);
        } else if (status >= 500 || status === 0) {
          this.fail(this.failedMessageValue);
        } else {
          this.render(status);
        }
      }

      render(status) {
        window.removeEventListener("beforeunload", this.warnBeforeLeaving);
        const html = this.request.responseText;
        const redirected = this.request.responseURL !== this.element.action;
        const location = redirected ? this.request.responseURL : this.element.action;

        if (this.trackedAssetsChanged(html)) {
          this.replaceDocument(location, html);
          return;
        }

        window.Turbo.cache.clear();
        window.Turbo.visit(location, {
          action: "advance",
          shouldCacheSnapshot: false,
          response: { statusCode: status, redirected, responseHTML: html },
        });
      }

      trackedAssetsChanged(html) {
        const signature = (doc) =>
          Array.from(doc.head.querySelectorAll("[data-turbo-track=reload]"), (element) => element.src || element.href).join(" ");

        return signature(document) !== signature(new DOMParser().parseFromString(html, "text/html"));
      }

      replaceDocument(location, html) {
        window.history.pushState({}, "", location);
        document.open();
        document.write(html);
        document.close();
      }

      fail(message) {
        this.reset();
        this.showError(message);
        this.submitter?.focus();
      }

      reset() {
        window.removeEventListener("beforeunload", this.warnBeforeLeaving);
        this.removeBar();
        this.restoreSubmitter();
      }

      showBar() {
        this.removeBar();
        this.announcedQuarter = 0;

        this.bar = document.createElement("div");
        this.bar.className = "upload-progress";
        this.bar.setAttribute("role", "progressbar");
        this.bar.setAttribute("aria-label", this.labelValue);
        this.bar.setAttribute("aria-valuemin", "0");
        this.bar.setAttribute("aria-valuemax", "100");
        this.bar.setAttribute("aria-valuenow", "0");

        this.indicator = document.createElement("div");
        this.indicator.className = "upload-progress__indicator";
        this.bar.appendChild(this.indicator);

        this.status = document.createElement("p");
        this.status.className = "fr-sr-only";
        this.status.setAttribute("aria-live", "polite");

        document.body.prepend(this.bar, this.status);
        setTimeout(() => this.status.textContent || this.announce(this.sendingMessageValue), 100);
      }

      removeBar() {
        this.bar?.remove();
        this.status?.remove();
      }

      announce(message) {
        this.status.textContent = message;
      }

      disableSubmitter() {
        if (!this.submitter) {
          return;
        }

        this.submitterLabel ??= this.submitterLabelText();
        this.submitter.disabled = true;
      }

      restoreSubmitter() {
        if (this.submitter) {
          this.submitter.disabled = false;
          this.setSubmitterLabel(this.submitterLabel);
        }
      }

      submitterLabelText() {
        return this.submitter.tagName === "INPUT" ? this.submitter.value : this.submitter.textContent;
      }

      setSubmitterLabel(label) {
        if (!this.submitter || label === undefined) {
          return;
        }

        if (this.submitter.tagName === "INPUT") {
          this.submitter.value = label;
        } else {
          this.submitter.textContent = label;
        }
      }

      showError(message) {
        this.error = document.createElement("div");
        this.error.className = "fr-alert fr-alert--error fr-alert--sm fr-mb-3w";
        this.error.setAttribute("role", "alert");

        const text = document.createElement("p");
        text.textContent = message;
        this.error.appendChild(text);

        this.element.prepend(this.error);
      }

      clearError() {
        this.error?.remove();
      }

      warnBeforeLeaving(event) {
        event.preventDefault();
        event.returnValue = "";
      }
    }
  );
});
