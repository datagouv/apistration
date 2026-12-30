document.addEventListener("turbo:load", function () {
  window.Stimulus.register(
    "disclosure",
    class extends window.StimulusController {
      static targets = ["button", "content"];

      toggle() {
        const expanded = this.contentTarget.hidden;

        this.contentTarget.hidden = !expanded;
        this.buttonTarget.setAttribute("aria-expanded", String(expanded));
        this.buttonTarget.classList.toggle("fr-icon-arrow-up-s-line", expanded);
        this.buttonTarget.classList.toggle("fr-icon-arrow-down-s-line", !expanded);
      }
    }
  );
});
