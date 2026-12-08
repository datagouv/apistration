document.addEventListener("turbo:load", function () {
  window.Stimulus.register(
    "clipboard",
    class extends window.StimulusController {
      static targets = ["source", "status"];
      static values = {
        alertMessage: String,
      };

      copy() {
        const masked = this.sourceTarget.type === "password";

        if (masked) {
          this.sourceTarget.type = "text";
        }

        try {
          this.sourceTarget.select();
          document.execCommand("copy");
        } finally {
          if (masked) {
            this.sourceTarget.type = "password";
            this.sourceTarget.setSelectionRange(0, 0);
          }
        }

        if (this.hasStatusTarget) {
          this.statusTarget.textContent = this.alertMessageValue;
        } else if (this.hasAlertMessageValue) {
          alert(this.alertMessageValue);
        }
      }
    }
  );
});
