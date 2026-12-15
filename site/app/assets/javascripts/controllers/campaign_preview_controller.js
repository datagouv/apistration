document.addEventListener("turbo:load", function () {
  window.Stimulus.register(
    "campaign-preview",
    class extends window.StimulusController {
      static targets = ["frame"];
      static values = { url: String };

      refresh(event) {
        if (!event.target.name) return;

        clearTimeout(this.timeout);
        this.timeout = setTimeout(() => this.load(), 300);
      }

      load() {
        const params = new URLSearchParams(new FormData(this.element));
        params.delete("authenticity_token");
        this.frameTarget.src = `${this.urlValue}?${params}`;
      }
    }
  );
});
