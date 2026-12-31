document.addEventListener("turbo:load", function () {
  window.Stimulus.register(
    "unsaved-forms",
    class extends window.StimulusController {
      warn(event) {
        const labels = this.unsavedLabels(event.target);

        if (labels.length === 0) {
          return;
        }

        const submitter = event.submitter ?? event.target;
        const question = submitter.dataset.turboConfirm ?? "Continuer sans les enregistrer ?";

        if (window.confirm(`Modifications non enregistrées, qui seront perdues : ${labels.join(", ")}.\n\n${question}`)) {
          this.skipTurboConfirmation(submitter);
        } else {
          event.preventDefault();
          event.stopPropagation();
        }
      }

      skipTurboConfirmation(submitter) {
        const confirmation = submitter.dataset.turboConfirm;

        if (confirmation === undefined) {
          return;
        }

        delete submitter.dataset.turboConfirm;
        setTimeout(() => (submitter.dataset.turboConfirm = confirmation));
      }

      unsavedLabels(submittedForm) {
        return Array.from(this.element.querySelectorAll("form"))
          .filter((form) => form !== submittedForm)
          .flatMap((form) => this.unsavedFields(form))
          .map((field) => this.labelOf(field));
      }

      unsavedFields(form) {
        const fields = Array.from(form.elements).filter((field) => field.labels?.length > 0);

        return this.isRefused(form) ? fields : fields.filter((field) => this.isModified(field));
      }

      isRefused(form) {
        return form.querySelector('[aria-invalid="true"]') !== null;
      }

      isModified(field) {
        switch (field.type) {
          case "checkbox":
          case "radio":
            return field.checked !== field.defaultChecked;
          case "select-one":
            return field.selectedOptions[0] !== this.initialOption(field);
          default:
            return field.value !== field.defaultValue || field.validity.badInput;
        }
      }

      initialOption(select) {
        const options = Array.from(select.options);

        return options.find((option) => option.defaultSelected) ?? options[0];
      }

      labelOf(field) {
        const texts = Array.from(field.labels[0].childNodes, (node) => node.textContent.trim());

        return texts.find((text) => text !== "");
      }
    }
  );
});
