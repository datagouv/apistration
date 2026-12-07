function registerModalTitleController() {
  if (window.Stimulus.router.modulesByIdentifier.has('modal-title')) return;

  window.Stimulus.register(
    "modal-title",
    class extends window.StimulusController {
      name() {
        const heading = this.element.querySelector("turbo-frame h1, turbo-frame h2, turbo-frame h3");

        if (!heading) {
          this.element.removeAttribute("aria-labelledby");
          return;
        }

        if (!heading.id) heading.id = `${this.element.id}-title`;
        this.element.setAttribute("aria-labelledby", heading.id);
      }
    }
  );
}

document.addEventListener("turbo:load", registerModalTitleController);
document.addEventListener("DOMContentLoaded", registerModalTitleController);
