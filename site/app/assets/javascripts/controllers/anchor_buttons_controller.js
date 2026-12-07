function copyAnchor(button) {
  const pageURLNoAnchor = document.URL.replace(/\?.*$/, "").replace(/#.*$/, "")
  const pageURLWithAnchor = pageURLNoAnchor + '#' + button.id.replace('button-anchor-', '')

  navigator.clipboard.writeText(pageURLWithAnchor)
    .then(() => addTooltip(button.id, 'Lien copié !'));
}

document.addEventListener("turbo:load", function () {
  window.Stimulus.register(
    "anchor-buttons",
    class extends window.StimulusController {
      static values = {
        tags: Array
      }

      initialize() {
        this.addAllAnchorCopyButtons();
      };

      addAllAnchorCopyButtons() {
        document.querySelectorAll(this.tagsValue).forEach((title) => this.addAnchorCopyButton(title))
      }

      addAnchorCopyButton(title) {
        if (!title || !title.id || this._anchorExist(title.id))
          return

        const headings = 'h1, h2, h3, h4, h5, h6'
        const heading = title.matches(headings) ? title : title.querySelector(headings)
        if (!heading)
          return

        heading.before(this._buildAnchorCopyButton(title.id, heading));
      };

      // private

      _anchorExist(id) {
        return document.getElementById(`button-anchor-${id}`) != null;
      }

      _buildAnchorCopyButton(id, heading) {
        const anchorCopyButton = document.createElement('button');

        anchorCopyButton.type = 'button';
        anchorCopyButton.id = `button-anchor-${id}`;
        anchorCopyButton.classList.add('fr-btn', 'fr-btn--tertiary-no-outline', 'fr-btn--sm', 'fr-icon-links-line', 'fr-copy-anchor-btn');
        anchorCopyButton.textContent = `Copier le lien vers la section « ${this._spokenText(heading)} »`;
        anchorCopyButton.addEventListener('click', () => copyAnchor(anchorCopyButton));

        return anchorCopyButton;
      };

      _spokenText(heading) {
        const copy = heading.cloneNode(true);
        copy.querySelectorAll('[aria-hidden="true"]').forEach((hidden) => hidden.remove());

        return copy.textContent.replace(/\s+/g, ' ').trim();
      };
    }
  )
});
