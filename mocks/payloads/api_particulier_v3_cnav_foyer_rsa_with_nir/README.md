# [NIR] Composition du foyer RSA
* [200-cas-couple-sans-enfant.yaml](200-cas-couple-sans-enfant.yaml)

  Status `200`

  Foyer RSA avec un couple allocataire/conjoint et aucune personne à charge, appel avec le NIR et le nom de naissance

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nir": "1800908480107",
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
      "beneficiaires": [
        {
          "nom_naissance": "MARTIN",
          "nom_usage": null,
          "prenoms": "Alice",
          "date_naissance": "1985-06-15",
          "sexe": "F",
          "qualite": "allocataire"
        },
        {
          "nom_naissance": "PETIT",
          "nom_usage": "MARTIN",
          "prenoms": "Paul",
          "date_naissance": "1983-02-09",
          "sexe": "M",
          "qualite": "conjoint"
        }
      ],
      "personnes_a_charge": []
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
    -G -d 'recipient=13002526500013' -d 'nir=1800908480107' -d 'nomNaissance=MARTIN' \
    --url "https://staging.particulier.api.gouv.fr/v3/dss/foyer_rsa/nir"
  ```

  </p>
  </details>
* [404.yaml](404.yaml)

  Status `404`

  Dossier allocataire non trouvé

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nir": "2750808404107",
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
    -G -d 'recipient=13002526500013' -d 'nir=2750808404107' -d 'nomNaissance=LEFEBVRE' \
    --url "https://staging.particulier.api.gouv.fr/v3/dss/foyer_rsa/nir"
  ```

  </p>
  </details>
