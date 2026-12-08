document.addEventListener("turbo:load", function () {
  window.Stimulus.register(
    "clipboard",
    class extends window.StimulusController {
      static targets = ["source", "status"];
      static values = {
        alertMessage: String,
        copiedMessage: String,
        copyFailedMessage: String,
      };

      copy() {
        const masked = this.sourceTarget.type === "password";
        let copied = false;

        if (masked) {
          this.sourceTarget.type = "text";
        }

        try {
          this.sourceTarget.select();
          copied = document.execCommand("copy");
        } finally {
          if (masked) {
            this.sourceTarget.type = "password";
            this.sourceTarget.setSelectionRange(0, 0);
          }
        }

        if (this.hasStatusTarget) {
          this.statusTarget.textContent = copied ? this.copiedMessageValue : this.copyFailedMessageValue;
        }

        if (copied && this.hasAlertMessageValue) {
          alert(this.alertMessageValue);
        }
      }
    }
  );
});
