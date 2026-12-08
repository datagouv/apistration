document.addEventListener("turbo:load", function () {
  window.Stimulus.register(
    "account-view",
    class extends window.StimulusController {
      static targets = ["toggle"];
      static storageKey = "account-view-expert";

      connect() {
        this.apply(this.storedExpert());
      }

      switch() {
        this.store(this.toggleTarget.checked);
        this.apply(this.toggleTarget.checked);
      }

      apply(expert) {
        this.toggleTarget.checked = expert;
        this.element.classList.toggle("account-view--simple", !expert);
      }

      storedExpert() {
        try {
          return window.localStorage.getItem(this.constructor.storageKey) === "true";
        } catch {
          return false;
        }
      }

      store(expert) {
        try {
          window.localStorage.setItem(this.constructor.storageKey, String(expert));
        } catch {}
      }
    }
  );
});
