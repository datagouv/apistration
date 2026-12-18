# [Identité] Synthèse des revenus et prestations mensuels issus du Dispositif de Ressources Mensuelles (DRM)
* [200-identite-cas-nominal.yaml](200-identite-cas-nominal.yaml)

  Status `200`

  Salarié percevant aussi une allocation chômage et une prestation familiale

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nomNaissance": "Dupont",
    "prenoms": [
      "jean",
      "charlie"
    ],
    "anneeDateNaissance": 1980,
    "moisDateNaissance": 1,
    "jourDateNaissance": 1,
    "sexeEtatCivil": "M",
    "codeCogInseePaysNaissance": "99100"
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
            "prestations_sociales": 0,
            "total": 1730.1
          },
          "net_fiscal": {
            "revenus_activite": 1320.55,
            "revenus_remplacement": 500,
            "prestations_sociales": 120,
            "total": 1940.55
          }
        },
        {
          "mois": "2025-02",
          "net_social": {
            "revenus_activite": 1250.1,
            "revenus_remplacement": 0,
            "prestations_sociales": 0,
            "total": 1250.1
          },
          "net_fiscal": {
            "revenus_activite": 1320.55,
            "revenus_remplacement": 0,
            "prestations_sociales": 120,
            "total": 1440.55
          }
        },
        {
          "mois": "2025-03",
          "net_social": {
            "revenus_activite": 1300,
            "revenus_remplacement": 0,
            "prestations_sociales": 0,
            "total": 1300
          },
          "net_fiscal": {
            "revenus_activite": 1374.2,
            "revenus_remplacement": 0,
            "prestations_sociales": 120,
            "total": 1494.2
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
              "net_social": null,
              "net_fiscal": 120
            },
            {
              "mois": "2025-02",
              "net_social": null,
              "net_fiscal": 120
            },
            {
              "mois": "2025-03",
              "net_social": null,
              "net_fiscal": 120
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
  curl -H "Authorization: Bearer $token" \
    -G -d 'recipient=13002526500013' -d 'nomNaissance=Dupont' -d 'prenoms[]=jean' -d 'prenoms[]=charlie' -d 'anneeDateNaissance=1980' -d 'moisDateNaissance=1' -d 'jourDateNaissance=1' -d 'sexeEtatCivil=M' -d 'codeCogInseePaysNaissance=99100' \
    --url "https://staging.particulier.api.gouv.fr/v3/dss/ressources/identite"
  ```

  </p>
  </details>
* [200-identite-sans-ressources.yaml](200-identite-sans-ressources.yaml)

  Status `200`

  Personne identifiée sans aucune ressource sur la période

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nomNaissance": "Martin",
    "prenoms": [
      "alice"
    ],
    "anneeDateNaissance": 1985,
    "moisDateNaissance": 6,
    "jourDateNaissance": 15,
    "sexeEtatCivil": "F",
    "codeCogInseePaysNaissance": "99100"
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
        "date_debut": null,
        "date_fin": null
      }
    }
  }
  ```

  </p>
  </details>

  <details><summary>Commande cURL</summary>
  <p>

  ```bash
  curl -H "Authorization: Bearer $token" \
    -G -d 'recipient=13002526500013' -d 'nomNaissance=Martin' -d 'prenoms[]=alice' -d 'anneeDateNaissance=1985' -d 'moisDateNaissance=6' -d 'jourDateNaissance=15' -d 'sexeEtatCivil=F' -d 'codeCogInseePaysNaissance=99100' \
    --url "https://staging.particulier.api.gouv.fr/v3/dss/ressources/identite"
  ```

  </p>
  </details>
* [404.yaml](404.yaml)

  Status `422`

  Personne non identifiée par la Sécurité sociale

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "nomNaissance": "Lefebvre",
    "prenoms": [
      "claire"
    ],
    "anneeDateNaissance": 1980,
    "moisDateNaissance": 1,
    "jourDateNaissance": 1,
    "sexeEtatCivil": "M",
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
        "code": "36560",
        "title": "Identité non reconnue par le fournisseur de données",
        "detail": "Les paramètres d'identité fournis ne correspondent à aucune personne connue du fournisseur de données.",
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
  curl -H "Authorization: Bearer $token" \
    -G -d 'recipient=13002526500013' -d 'nomNaissance=Lefebvre' -d 'prenoms[]=claire' -d 'anneeDateNaissance=1980' -d 'moisDateNaissance=1' -d 'jourDateNaissance=1' -d 'sexeEtatCivil=M' -d 'codeCogInseePaysNaissance=99100' \
    --url "https://staging.particulier.api.gouv.fr/v3/dss/ressources/identite"
  ```

  </p>
  </details>
