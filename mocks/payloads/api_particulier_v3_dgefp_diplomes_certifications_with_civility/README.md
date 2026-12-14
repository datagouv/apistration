# [Identité] API Diplômes et certifications
* [200-plusieurs-certifications.yaml](200-plusieurs-certifications.yaml)

  Status `200`

  ## PERSONNE TITULAIRE DE DEUX CERTIFICATIONS

Ce cas représente une personne ayant obtenu un titre professionnel
puis une certification du répertoire spécifique.

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nomNaissance": "DUPONT",
    "prenoms": [
      "MARIE",
      "LOUISE"
    ],
    "anneeDateNaissance": 1990,
    "moisDateNaissance": 3,
    "jourDateNaissance": 14,
    "sexeEtatCivil": "F"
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
        },
        {
          "code_certification": "RS5487",
          "libelle_certification": "Sauveteur secouriste du travail",
          "type_certification": "RS",
          "niveau_certification": null,
          "type_diplome": null,
          "libelle_diplome": null,
          "date_debut_validite": "2024-02-09",
          "date_fin_validite": "2026-02-09",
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
  curl -H "Authorization: Bearer $token" \
    -G -d 'recipient=13002526500013' -d 'nomNaissance=DUPONT' -d 'prenoms[]=MARIE' -d 'prenoms[]=LOUISE' -d 'anneeDateNaissance=1990' -d 'moisDateNaissance=3' -d 'jourDateNaissance=14' -d 'sexeEtatCivil=F' \
    --url "https://staging.particulier.api.gouv.fr/v3/dgefp/diplomes_certifications/identite"
  ```

  </p>
  </details>
* [200-une-certification-avec-commune.yaml](200-une-certification-avec-commune.yaml)

  Status `200`

  ## PERSONNE TITULAIRE D'UN DIPLÔME, APPEL AVEC COMMUNE DE NAISSANCE

Ce cas représente une personne titulaire d'un BTS, recherchée avec
le code COG de sa commune de naissance.

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nomNaissance": "MARTIN",
    "prenoms": [
      "JEAN"
    ],
    "anneeDateNaissance": 1985,
    "moisDateNaissance": 7,
    "jourDateNaissance": 22,
    "sexeEtatCivil": "M",
    "codeCogInseeCommuneNaissance": "69123"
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
          "code_certification": "RNCP38362",
          "libelle_certification": "BTS Management commercial opérationnel",
          "type_certification": "RNCP",
          "niveau_certification": "5",
          "type_diplome": "Brevet de technicien supérieur",
          "libelle_diplome": "BTS Management commercial opérationnel",
          "date_debut_validite": "2022-07-05",
          "date_fin_validite": null,
          "mention": "Bien",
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
  curl -H "Authorization: Bearer $token" \
    -G -d 'recipient=13002526500013' -d 'nomNaissance=MARTIN' -d 'prenoms[]=JEAN' -d 'anneeDateNaissance=1985' -d 'moisDateNaissance=7' -d 'jourDateNaissance=22' -d 'sexeEtatCivil=M' -d 'codeCogInseeCommuneNaissance=69123' \
    --url "https://staging.particulier.api.gouv.fr/v3/dgefp/diplomes_certifications/identite"
  ```

  </p>
  </details>
* [404.yaml](404.yaml)

  Status `404`

  Aucun diplôme ni certification trouvé pour cette identité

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
  curl -H "Authorization: Bearer $token" \
    -G -d 'recipient=13002526500013' -d 'nomNaissance=INCONNU' -d 'prenoms[]=PERSONNE' -d 'anneeDateNaissance=1990' -d 'moisDateNaissance=1' -d 'jourDateNaissance=1' -d 'sexeEtatCivil=M' \
    --url "https://staging.particulier.api.gouv.fr/v3/dgefp/diplomes_certifications/identite"
  ```

  </p>
  </details>
