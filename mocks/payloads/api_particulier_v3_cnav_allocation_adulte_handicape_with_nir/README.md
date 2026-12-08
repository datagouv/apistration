# [NIR] Statut allocation adulte handicapé (AAH)
* [200_beneficiaire.yaml](200_beneficiaire.yaml)

  Status `200`

  ## Bénéficiaire

Appel avec le NIR et le nom de naissance.

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nir": "1800908480103",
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
      "date_debut_droit": "2022-11-29"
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
    -G -d 'recipient=13002526500013' -d 'nir=1800908480103' -d 'nomNaissance=MARTIN' \
    --url "https://staging.particulier.api.gouv.fr/v3/dss/allocation_adulte_handicape/nir"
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
    "nir": "2750808404103",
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
    -G -d 'recipient=13002526500013' -d 'nir=2750808404103' -d 'nomNaissance=LEFEBVRE' \
    --url "https://staging.particulier.api.gouv.fr/v3/dss/allocation_adulte_handicape/nir"
  ```

  </p>
  </details>
