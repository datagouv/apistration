document.addEventListener("turbo:load", function () {
  window.Stimulus.register(
    "dismissible",
    class extends window.StimulusController {
      dismiss() {
        this.element.remove();
      }
    }
  );
});
