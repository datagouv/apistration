document.addEventListener("turbo:load", function () {
  const normalize = (text) =>
    text.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();

  window.Stimulus.register(
    "dsfr-searchable-select",
    class extends window.StimulusController {
      static targets = [
        "container",
        "trigger",
        "dropdown",
        "label",
        "listbox",
        "searchInput",
        "emptyState",
        "srAnnouncement",
        "nativeSelect",
      ];

      connect() {
        this.handleClickOutside = this.handleClickOutside.bind(this);
        document.addEventListener("click", this.handleClickOutside, true);
        this.nativeSelectTarget.classList.add("fr-hidden");
        this.containerTarget.classList.remove("dsfrx-searchable-select--js-only");
      }

      disconnect() {
        document.removeEventListener("click", this.handleClickOutside, true);
      }

      toggle(event) {
        event.preventDefault();
        event.stopPropagation();

        if (this.isOpen()) {
          this.close();
        } else {
          this.open();
        }
      }

      handleTriggerKeydown(event) {
        if (["ArrowDown", "ArrowUp", "Enter", " "].includes(event.key)) {
          event.preventDefault();
          this.open();
        } else if (event.key === "Escape" && this.isOpen()) {
          event.preventDefault();
          this.close();
        }
      }

      handleSearchKeydown(event) {
        switch (event.key) {
          case "ArrowDown":
            event.preventDefault();
            this.focusOption(this.visibleOptions()[0]);
            break;
          case "Enter":
            event.preventDefault();
            this.choose(this.visibleOptions()[0]);
            break;
          case "Escape":
            event.preventDefault();
            this.closeAndFocusTrigger();
            break;
          case "Tab":
            this.close();
            break;
        }
      }

      handleOptionKeydown(event) {
        const options = this.visibleOptions();
        const index = options.indexOf(event.currentTarget);

        switch (event.key) {
          case "ArrowDown":
            event.preventDefault();
            this.focusOption(options[Math.min(index + 1, options.length - 1)]);
            break;
          case "ArrowUp":
            event.preventDefault();
            this.focusOptionOrSearch(options[index - 1]);
            break;
          case "Home":
            event.preventDefault();
            this.focusOption(options[0]);
            break;
          case "End":
            event.preventDefault();
            this.focusOption(options[options.length - 1]);
            break;
          case "Enter":
          case " ":
            event.preventDefault();
            this.choose(event.currentTarget);
            break;
          case "Escape":
            event.preventDefault();
            this.closeAndFocusTrigger();
            break;
          case "Tab":
            this.close();
            break;
        }
      }

      selectOption(event) {
        event.preventDefault();
        event.stopPropagation();
        this.choose(event.currentTarget);
      }

      search() {
        const query = normalize(this.searchInputTarget.value.trim());
        let visibleCount = 0;

        this.allOptions().forEach((option) => {
          const matches = this.matches(option, query);
          option.classList.toggle("fr-hidden", !matches);
          if (matches) visibleCount++;
        });

        this.listboxTarget.querySelectorAll('li[role="group"]').forEach((group) => {
          const hasVisibleOption = group.querySelector('li[role="option"]:not(.fr-hidden)');
          group.classList.toggle("fr-hidden", !hasVisibleOption);
        });

        this.emptyStateTarget.classList.toggle("fr-hidden", visibleCount > 0);
        this.highlightFirstMatch(query);
        this.listboxTarget.scrollTop = 0;
        this.announceResults(visibleCount);
      }

      matches(option, query) {
        const words = query.split(/\s+/);
        const text = normalize(option.dataset.search);
        const value = normalize(option.dataset.value);
        const valueSegments = value.split("/");

        return words.every((word) => text.includes(word) || valueSegments.includes(word)) || value.includes(query);
      }

      choose(option) {
        if (!option) return;

        this.allOptions().forEach((other) => other.setAttribute("aria-selected", "false"));
        option.setAttribute("aria-selected", "true");
        this.labelTarget.textContent = option.dataset.label;
        this.labelTarget.classList.remove("dsfrx-searchable-select--placeholder");
        this.closeAndFocusTrigger();

        if (this.nativeSelectTarget.value === option.dataset.value) return;

        this.nativeSelectTarget.value = option.dataset.value;
        this.nativeSelectTarget.dispatchEvent(new Event("change", { bubbles: true }));
      }

      announceResults(count) {
        this.srAnnouncementTarget.textContent = "";

        setTimeout(() => {
          if (count === 0) {
            this.srAnnouncementTarget.textContent = "Aucun résultat disponible";
          } else if (count === 1) {
            this.srAnnouncementTarget.textContent = "1 résultat disponible";
          } else {
            this.srAnnouncementTarget.textContent = `${count} résultats disponibles`;
          }
        }, 100);
      }

      open() {
        this.dropdownTarget.classList.remove("fr-hidden");
        this.triggerTarget.setAttribute("aria-expanded", "true");
        this.searchInputTarget.value = "";
        this.search();
        this.searchInputTarget.focus();
        this.scrollToSelected();
      }

      highlightFirstMatch(query) {
        const firstMatch = query ? this.visibleOptions()[0] : null;

        this.allOptions().forEach((option) => {
          option.classList.toggle("dsfrx-searchable-select__item--first-match", option === firstMatch);
        });
      }

      scrollToSelected() {
        const selected = this.listboxTarget.querySelector('[aria-selected="true"]');

        if (selected) {
          this.listboxTarget.scrollTop = selected.offsetTop - this.listboxTarget.clientHeight / 2;
        }
      }

      close() {
        this.dropdownTarget.classList.add("fr-hidden");
        this.triggerTarget.setAttribute("aria-expanded", "false");
      }

      focusTrigger(event) {
        event.preventDefault();
        this.triggerTarget.focus();
      }

      closeAndFocusTrigger() {
        this.close();
        this.triggerTarget.focus();
      }

      isOpen() {
        return !this.dropdownTarget.classList.contains("fr-hidden");
      }

      handleClickOutside(event) {
        if (!this.element.contains(event.target)) {
          this.close();
        }
      }

      focusOption(option) {
        if (option) option.focus();
      }

      focusOptionOrSearch(option) {
        if (option) {
          this.focusOption(option);
        } else {
          this.searchInputTarget.focus();
        }
      }

      allOptions() {
        return Array.from(this.listboxTarget.querySelectorAll('li[role="option"]'));
      }

      visibleOptions() {
        return this.allOptions().filter((option) => !option.classList.contains("fr-hidden"));
      }
    }
  );
});
