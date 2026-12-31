document.addEventListener("turbo:load", function () {
  window.Stimulus.register(
    "recipient-selection",
    class extends window.StimulusController {
      static targets = ["group", "person", "excluded", "count"];

      connect() {
        this.excludedKeys = new Set([...this.excludedTarget.querySelectorAll('input[name="excluded[]"]')].map((field) => field.value));
        this.unchecked = new Set(this.groupTargets.filter((group) => !group.checked).map((group) => group.value));
        this.personTargets
          .filter((person) => !person.checked && !this.unchecked.has(person.dataset.group))
          .forEach((person) => this.excludedKeys.add(person.dataset.key));
        this.refresh();
      }

      toggleGroup({ currentTarget: group }) {
        if (group.checked) {
          this.unchecked.delete(group.value);
          if (this.everyoneExcluded(group)) {
            this.peopleOf(group).forEach((person) => this.excludedKeys.delete(person.dataset.key));
          }
        } else {
          this.unchecked.add(group.value);
        }
        this.refresh();
      }

      togglePerson({ currentTarget: person }) {
        if (person.checked) {
          this.excludedKeys.delete(person.dataset.key);
        } else {
          this.excludedKeys.add(person.dataset.key);
        }
        this.refresh();
      }

      refresh() {
        this.personTargets.forEach((person) => {
          const groupUnchecked = this.unchecked.has(person.dataset.group);

          person.disabled = groupUnchecked;
          person.checked = !groupUnchecked && !this.excludedKeys.has(person.dataset.key);
        });
        this.groupTargets.forEach((group) => this.refreshGroup(group));
        this.excludedTarget.replaceChildren(
          ...[...this.excludedKeys].map((key) => this.hiddenField("excluded[]", key)),
          ...this.emptiedGroups().map((group) => this.hiddenField("targets[]", group.value))
        );
        this.refreshCount();
      }

      refreshGroup(group) {
        const people = this.peopleOf(group);
        const kept = people.filter((person) => person.checked).length;

        group.checked = kept > 0;
        group.indeterminate = kept > 0 && kept < people.length;
      }

      refreshCount() {
        if (!this.hasCountTarget) return;

        const count = new Set(this.personTargets.filter((person) => person.checked).map((person) => person.dataset.key)).size;
        const plural = count > 1 ? "s" : "";
        const text = `${count.toLocaleString("fr-FR")} personne${plural} sélectionnée${plural}`;

        if (this.countTarget.textContent !== text) this.countTarget.textContent = text;
      }

      peopleOf(group) {
        return this.personTargets.filter((person) => person.dataset.group === group.value);
      }

      everyoneExcluded(group) {
        return this.peopleOf(group).every((person) => this.excludedKeys.has(person.dataset.key));
      }

      emptiedGroups() {
        return this.groupTargets.filter((group) => !group.checked && !this.unchecked.has(group.value));
      }

      hiddenField(name, value) {
        const field = document.createElement("input");

        field.type = "hidden";
        field.name = name;
        field.value = value;
        return field;
      }
    }
  );
});
