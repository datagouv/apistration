document.addEventListener("turbo:load", function () {
  window.Stimulus.register(
    "token-choice",
    class extends window.StimulusController {
      static targets = ["select", "submit", "status"];

      connect() {
        if (this.hasSubmitTarget) this.submitTarget.classList.add("fr-hidden");
      }

      choose() {
        const tokenId = this.selectTarget.value;

        this.element.querySelectorAll("[data-token-choice-token-id]").forEach((element) => {
          element.hidden = element.dataset.tokenChoiceTokenId !== tokenId;
        });
        this.statusTarget.textContent = this.selectTarget.selectedOptions[0].dataset.announcement;
      }
    }
  );
});
