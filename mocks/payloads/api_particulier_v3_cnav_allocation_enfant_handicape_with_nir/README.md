# [NIR] Statut allocation d'éducation de l'enfant handicapé (AEEH)
* [200_beneficiaire.yaml](200_beneficiaire.yaml)

  Status `200`

  ## Bénéficiaire

Appel avec le NIR et le nom de naissance.

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nir": "1800908480105",
    "nomNaissance": "MARTIN"
  }
  ```

  </p>
  </details>

  <details><summary>Réponse API</summary>
  <p>

  ```json
  {
    "data": {
      "status": "allocataire",
      "date_debut_droit": "2023-06-15"
    },
    "links": {},
    "meta": {}
  }
  ```

  </p>
  </details>

  <details><summary>Commande cURL</summary>
  <p>

  ```bash
  curl -H "Authorization: Bearer $token" \
    -G -d 'recipient=13002526500013' -d 'nir=1800908480105' -d 'nomNaissance=MARTIN' \
    --url "https://staging.particulier.api.gouv.fr/v3/dss/allocation_enfant_handicape/nir"
  ```

  </p>
  </details>
* [404.yaml](404.yaml)

  Status `404`

  ## Allocataire non trouvé

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nir": "2750808404105",
    "nomNaissance": "LEFEBVRE"
  }
  ```

  </p>
  </details>

  <details><summary>Réponse API</summary>
  <p>

  ```json
  {
    "errors": [
      {
        "code": "23003",
        "title": "Dossier allocataire absent CNAF",
        "detail": "Le dossier allocataire n'a pas été trouvé auprès de la CNAF.",
        "source": null,
        "meta": {
          "provider": "CNAF",
          "origin": "CNAF"
        }
      }
    ]
  }
  ```

  </p>
  </details>

  <details><summary>Commande cURL</summary>
  <p>

  ```bash
  curl -H "Authorization: Bearer $token" \
    -G -d 'recipient=13002526500013' -d 'nir=2750808404105' -d 'nomNaissance=LEFEBVRE' \
    --url "https://staging.particulier.api.gouv.fr/v3/dss/allocation_enfant_handicape/nir"
  ```

  </p>
  </details>
