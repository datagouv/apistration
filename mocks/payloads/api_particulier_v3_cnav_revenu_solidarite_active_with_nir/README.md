# [NIR] Statut revenu de solidarité active (RSA)
* [200_beneficiaire_majoration.yaml](200_beneficiaire_majoration.yaml)

  Status `200`

  ## Bénéficiaire avec majoration

Appel avec le NIR et le nom de naissance.

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nir": "1800908480100",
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
      "est_beneficiaire": true,
      "avec_majoration": true,
      "date_debut_droit": "1992-11-20"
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
    -G -d 'recipient=13002526500013' -d 'nir=1800908480100' -d 'nomNaissance=MARTIN' \
    --url "https://staging.particulier.api.gouv.fr/v3/dss/revenu_solidarite_active/nir"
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
    "nir": "2750808404100",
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
    -G -d 'recipient=13002526500013' -d 'nir=2750808404100' -d 'nomNaissance=LEFEBVRE' \
    --url "https://staging.particulier.api.gouv.fr/v3/dss/revenu_solidarite_active/nir"
  ```

  </p>
  </details>
