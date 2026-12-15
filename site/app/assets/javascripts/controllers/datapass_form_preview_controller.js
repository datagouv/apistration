document.addEventListener("turbo:load", function () {
  window.Stimulus.register(
    "datapass-form-preview",
    class extends window.StimulusController {
      static targets = ["form"];

      show() {
        const uid = this.element.querySelector("select").value;

        this.formTargets.forEach((form) => {
          form.hidden = form.dataset.uid !== uid;
        });
      }
    }
  );
});
