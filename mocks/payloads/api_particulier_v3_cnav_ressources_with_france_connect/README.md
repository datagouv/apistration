# [FranceConnect] Ressources perçues
* [404.yaml](404.yaml)

  Status `404`

  Personne non trouvée

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nomNaissance": "DUPONT",
    "prenoms": [
      "jean martin"
    ],
    "anneeDateNaissance": 2006,
    "moisDateNaissance": 1,
    "jourDateNaissance": 1,
    "sexeEtatCivil": "M",
    "codeCogInseeCommuneNaissance": "75101",
    "codeCogInseePaysNaissance": "99100"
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
        "code": "36003",
        "title": "Personne non trouvée",
        "detail": "Les paramètres fournis ne permettent pas de trouver la personne auprès de la Sécurité sociale.",
        "source": null,
        "meta": {
          "provider": "Sécurité sociale"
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
  curl -H "Authorization: Bearer $token_france_connect" --url "https://staging.particulier.api.gouv.fr/v3/dss/ressources/france_connect?recipient=13002526500013"
  ```

  </p>
  </details>
* [france_connect_cas_nominal.yaml](france_connect_cas_nominal.yaml)

  Status `200`

  Cas nominal avec l'identité pivot FranceConnect par défaut du bac à sable
d'intégration (Angela DUBOIS) : salariée, indemnisée et allocataire.

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nomNaissance": "DUBOIS",
    "prenoms": [
      "Angela",
      "Claire",
      "Louise"
    ],
    "anneeDateNaissance": 1962,
    "moisDateNaissance": 8,
    "jourDateNaissance": 24,
    "codeCogInseeCommuneNaissance": "75107",
    "codeCogInseePaysNaissance": "99100",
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
      "totaux_mensuels": [
        {
          "mois": "2025-01",
          "net_social": {
            "revenus_activite": 1250.1,
            "revenus_remplacement": 480,
            "prestations_sociales": 120,
            "total": 1850.1
          },
          "net_fiscal": {
            "revenus_activite": 1320.55,
            "revenus_remplacement": 500,
            "prestations_sociales": 0,
            "total": 1820.55
          }
        },
        {
          "mois": "2025-02",
          "net_social": {
            "revenus_activite": 1250.1,
            "revenus_remplacement": 0,
            "prestations_sociales": 120,
            "total": 1370.1
          },
          "net_fiscal": {
            "revenus_activite": 1320.55,
            "revenus_remplacement": 0,
            "prestations_sociales": 0,
            "total": 1320.55
          }
        },
        {
          "mois": "2025-03",
          "net_social": {
            "revenus_activite": 1300,
            "revenus_remplacement": 0,
            "prestations_sociales": 120,
            "total": 1420
          },
          "net_fiscal": {
            "revenus_activite": 1374.2,
            "revenus_remplacement": 0,
            "prestations_sociales": 0,
            "total": 1374.2
          }
        }
      ],
      "revenus_activite": [
        {
          "payeur": {
            "nom": "Entreprise Exemple",
            "siret": "39929935300011"
          },
          "montants_mensuels": [
            {
              "mois": "2025-01",
              "net_social": 1250.1,
              "net_fiscal": 1320.55
            },
            {
              "mois": "2025-02",
              "net_social": 1250.1,
              "net_fiscal": 1320.55
            },
            {
              "mois": "2025-03",
              "net_social": 1300,
              "net_fiscal": 1374.2
            }
          ]
        }
      ],
      "revenus_remplacement": [
        {
          "payeur": {
            "nom": "France Travail",
            "siret": "13000548100010"
          },
          "montants_mensuels": [
            {
              "mois": "2025-01",
              "net_social": 480,
              "net_fiscal": 500
            }
          ]
        }
      ],
      "prestations_sociales": [
        {
          "payeur": {
            "nom": "CAF Exemple",
            "siret": "77567131600098"
          },
          "montants_mensuels": [
            {
              "mois": "2025-01",
              "net_social": 120,
              "net_fiscal": 0
            },
            {
              "mois": "2025-02",
              "net_social": 120,
              "net_fiscal": 0
            },
            {
              "mois": "2025-03",
              "net_social": 120,
              "net_fiscal": 0
            }
          ]
        }
      ]
    },
    "links": {},
    "meta": {
      "periode": {
        "date_debut": "2025-01-01",
        "date_fin": "2025-03-31"
      }
    }
  }
  ```

  </p>
  </details>

  <details><summary>Commande cURL</summary>
  <p>

  ```bash
  curl -H "Authorization: Bearer $token_france_connect" --url "https://staging.particulier.api.gouv.fr/v3/dss/ressources/france_connect?recipient=13002526500013"
  ```

  </p>
  </details>
* [france_connect_sans_ressources.yaml](france_connect_sans_ressources.yaml)

  Status `200`

  Aucune ressource sur la période, avec l'identité pivot du jeton FranceConnect
« all_fc » du bac à sable d'intégration (Thomas DELATOUR).

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nomNaissance": "DELATOUR",
    "prenoms": [
      "Thomas"
    ],
    "anneeDateNaissance": 1994,
    "moisDateNaissance": 4,
    "jourDateNaissance": 16,
    "codeCogInseeCommuneNaissance": "75111",
    "codeCogInseePaysNaissance": "99100",
    "sexeEtatCivil": "M"
  }
  ```

  </p>
  </details>

  <details><summary>Réponse API</summary>
  <p>

  ```json
  {
    "data": {
      "totaux_mensuels": [],
      "revenus_activite": [],
      "revenus_remplacement": [],
      "prestations_sociales": []
    },
    "links": {},
    "meta": {
      "periode": {
        "date_debut": "2025-01-01",
        "date_fin": "2025-03-31"
      }
    }
  }
  ```

  </p>
  </details>

  <details><summary>Commande cURL</summary>
  <p>

  ```bash
  curl -H "Authorization: Bearer $token_france_connect" --url "https://staging.particulier.api.gouv.fr/v3/dss/ressources/france_connect?recipient=13002526500013"
  ```

  </p>
  </details>
