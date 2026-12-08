# [NIR] Quotient familial CAF & MSA
* [200-1_parent_3_mineurs.yaml](200-1_parent_3_mineurs.yaml)

  Status `200`

  ## Parent avec nom d'usage et trois enfants mineurs - QF CNAF de 699

Ce cas permet de tester :
- [Param. appel] Appel avec le NIR et le nom de naissance
- [Param. appel] Mois et année du QF recherché (août 2026)
- [Réponse] Nom d'usage présent dans la réponse
- [Réponse] Trois enfants mineurs rattachés
- [Réponse] Régime CNAF
- [Réponse] Quotient familial de 699

Les enfants sont calqués sur l'identité FranceConnect
`france_connect_200_cnaf_1_parent_3_mineurs.yml`.

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nir": "1690395277123",
    "nomNaissance": "MERCIER",
    "prenoms": [
      "PIERRE"
    ],
    "annee": 2026,
    "mois": 8
  }
  ```

  </p>
  </details>

  <details><summary>Réponse API</summary>
  <p>

  ```json
  {
    "data": {
      "allocataires": [
        {
          "nom_naissance": "MERCIER",
          "nom_usage": "DUBOIS",
          "prenoms": "PIERRE",
          "date_naissance": "1969-03-17",
          "sexe": "M"
        }
      ],
      "enfants": [
        {
          "nom_naissance": "MERCIER",
          "nom_usage": null,
          "prenoms": "PIERRE",
          "date_naissance": "2013-01-10",
          "sexe": "M"
        },
        {
          "nom_naissance": "MERCIER",
          "nom_usage": null,
          "prenoms": "ROBERT",
          "date_naissance": "2007-03-15",
          "sexe": "M"
        },
        {
          "nom_naissance": "MERCIER",
          "nom_usage": null,
          "prenoms": "HENRY",
          "date_naissance": "2022-06-20",
          "sexe": "M"
        }
      ],
      "adresse": {
        "destinataire": "Monsieur DUBOIS PIERRE",
        "complement_information": null,
        "complement_information_geographique": null,
        "numero_libelle_voie": "1 RUE MONTORGUEIL",
        "lieu_dit": null,
        "code_postal_ville": "75002 PARIS",
        "pays": "FRANCE"
      },
      "quotient_familial": {
        "fournisseur": "CNAF",
        "valeur": 699,
        "annee": 2026,
        "mois": 8,
        "annee_calcul": 2024,
        "mois_calcul": 12
      }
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
    -G -d 'recipient=13002526500013' -d 'nir=1690395277123' -d 'nomNaissance=MERCIER' -d 'prenoms[]=PIERRE' -d 'annee=2026' -d 'mois=8' \
    --url "https://staging.particulier.api.gouv.fr/v3/dss/quotient_familial/nir"
  ```

  </p>
  </details>
* [404.yaml](404.yaml)

  Status `404`

  Dossier non trouvé

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nir": "2750808404123",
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
    -G -d 'recipient=13002526500013' -d 'nir=2750808404123' -d 'nomNaissance=LEFEBVRE' \
    --url "https://staging.particulier.api.gouv.fr/v3/dss/quotient_familial/nir"
  ```

  </p>
  </details>
