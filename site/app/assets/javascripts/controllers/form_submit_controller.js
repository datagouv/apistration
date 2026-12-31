document.addEventListener("turbo:load", function () {
  window.Stimulus.register(
    "form-submit",
    class extends window.StimulusController {
      submit() {
        this.element.form.requestSubmit();
      }

      reloadWith({ params: { url } }) {
        const form = this.element.form;

        form.action = url;
        form.method = "get";
        form.submit();
      }
    }
  );
});
