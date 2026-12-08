# [FranceConnect] API Diplômes et certifications
* [404.yaml](404.yaml)

  Status `404`

  Aucun diplôme ni certification trouvé pour cette identité FranceConnect

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nomNaissance": "INCONNU",
    "prenoms": [
      "PERSONNE"
    ],
    "anneeDateNaissance": 1990,
    "moisDateNaissance": 1,
    "jourDateNaissance": 1,
    "sexeEtatCivil": "M"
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
        "code": "45003",
        "title": "Entité non trouvée",
        "detail": "Le ou les paramètre(s) d'entrée n'existent pas, ne sont pas connus, ou ne comportent aucune information pour cet appel. Veuillez vérifier que votre recherche est couverte par le périmètre de l'API.",
        "source": null,
        "meta": {
          "provider": "DGEFP"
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
  curl -H "Authorization: Bearer $token_france_connect" --url "https://staging.particulier.api.gouv.fr/v3/dgefp/diplomes_certifications/france_connect?recipient=13002526500013"
  ```

  </p>
  </details>
* [fake_france_connect_all_fc.yaml](fake_france_connect_all_fc.yaml)

  Status `200`

  ## PERSONNE TITULAIRE D'UN TITRE PROFESSIONNEL (Token all_fc)

Identité FranceConnect: Thomas DELATOUR (token all_fc).

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nomNaissance": "Delatour",
    "prenoms": [
      "Thomas"
    ],
    "anneeDateNaissance": 1994,
    "moisDateNaissance": 4,
    "jourDateNaissance": 16,
    "sexeEtatCivil": "M",
    "codeCogInseeCommuneNaissance": "75111"
  }
  ```

  </p>
  </details>

  <details><summary>Réponse API</summary>
  <p>

  ```json
  {
    "data": {
      "diplomes_et_certifications": [
        {
          "code_certification": "RNCP37805",
          "libelle_certification": "Développeur web et web mobile",
          "type_certification": "RNCP",
          "niveau_certification": "5",
          "type_diplome": "Titre professionnel",
          "libelle_diplome": "Titre professionnel développeur web et web mobile",
          "date_debut_validite": "2023-06-30",
          "date_fin_validite": null,
          "mention": "Admis",
          "certificateur": {
            "siret": "13002526500013",
            "raison_sociale": "DIRECTION INTERMINISTERIELLE DU NUMERIQUE"
          }
        }
      ]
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
  curl -H "Authorization: Bearer $token_france_connect" --url "https://staging.particulier.api.gouv.fr/v3/dgefp/diplomes_certifications/france_connect?recipient=13002526500013"
  ```

  </p>
  </details>
