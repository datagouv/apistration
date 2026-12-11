# Données fondations
* [200_fdd.yaml](200_fdd.yaml)

  Status `200`

  Fonds de dotation (FDD) sans SIRET, accessible uniquement par identifiant RNF, sans dirigeant déclaré au référentiel

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "siren_or_siret_or_rnf": "075-fdd-00700-07"
  }
  ```

  </p>
  </details>

  <details><summary>Réponse API</summary>
  <p>

  ```json
  {
    "data": {
      "identifiants": {
        "rnf": "075-FDD-00700-07",
        "siren": null,
        "siret_siege": null
      },
      "identite": {
        "type_fondation": "FDD",
        "nom": "MEET MY MAMA FUND",
        "etat": {
          "statut": "Active",
          "date_effet": "2023-03-08"
        },
        "date_creation": "2023-03-08",
        "duree": {
          "determinee": false,
          "date_terme": null
        },
        "cloture_exercice": {
          "mois": 12,
          "jour": 31
        },
        "adresse_siege": {
          "adresse_complete": "10 Rue de Penthièvre 75008 Paris",
          "numero_voie": "10",
          "libelle_voie": "Rue de Penthièvre",
          "code_insee": "75108",
          "code_postal": "75008",
          "commune": "Paris 8e Arrondissement",
          "pays": "France"
        },
        "courriel": "contact@fonds-exemple.fr",
        "telephone": "+33198765432"
      },
      "service_instructeur": {
        "code": "75",
        "libelle": "Paris"
      },
      "activites": {
        "objet": "Conduire et soutenir toutes missions d'intérêt général à caractère social, philanthropique, éducatif et humanitaire concourant à faciliter l'inclusion sociale, notamment des femmes.",
        "domaines_interet_general": [
          "Social",
          "Humanitaire",
          "Éducatif"
        ],
        "activite_internationale_prevue_par_statuts": false
      },
      "filiation": [],
      "dirigeants": [],
      "beneficiaires_effectifs": [],
      "situation_financiere": {
        "annees_subventions_publiques": [],
        "annees_appel_generosite_publique": [
          2023,
          2024
        ],
        "annees_financements_etrangers": [
          2024
        ]
      },
      "documents": [
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a40",
          "type": "Statuts",
          "nom_original": "Statuts fonds.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a41",
          "type": "Rapport d'activité",
          "nom_original": "Rapport d'activité 2025.pdf",
          "type_mime": "application/pdf",
          "taille": 121000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a42",
          "type": "Comptes",
          "nom_original": "Comptes annuels 2025.pdf",
          "type_mime": "application/pdf",
          "taille": 122000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a43",
          "type": "Décision administrative",
          "nom_original": "Récépissé de déclaration.pdf",
          "type_mime": "application/pdf",
          "taille": 123000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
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
    -G -d 'recipient=10000001700010' -d 'context=Contexte+de+la+requ%C3%AAte' -d 'object=Objet+de+la+requ%C3%AAte' \
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/fondations/075-fdd-00700-07"
  ```

  </p>
  </details>
* [200_fe.yaml](200_fe.yaml)

  Status `200`

  Fondation d'entreprise (FE) à durée déterminée

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "siren_or_siret_or_rnf": "075-fe-00117-05"
  }
  ```

  </p>
  </details>

  <details><summary>Réponse API</summary>
  <p>

  ```json
  {
    "data": {
      "identifiants": {
        "rnf": "075-FE-00117-05",
        "siren": "987654321",
        "siret_siege": "98765432100012"
      },
      "identite": {
        "type_fondation": "FE",
        "nom": "FONDATION D'ENTREPRISE EXEMPLE",
        "etat": {
          "statut": "Active",
          "date_effet": "2019-05-15"
        },
        "date_creation": "2019-05-15",
        "duree": {
          "determinee": true,
          "date_terme": "2029-05-14"
        },
        "cloture_exercice": {
          "mois": 12,
          "jour": 31
        },
        "adresse_siege": {
          "adresse_complete": "25 Avenue Exemple 75008 Paris",
          "numero_voie": "25",
          "libelle_voie": "Avenue Exemple",
          "code_insee": "75108",
          "code_postal": "75008",
          "commune": "Paris 8e Arrondissement",
          "pays": "France"
        },
        "courriel": "fondation@entreprise-exemple.fr",
        "telephone": "+33144556677"
      },
      "service_instructeur": {
        "code": "75",
        "libelle": "Paris"
      },
      "activites": {
        "objet": "Financer des actions d'intérêt général dans le domaine de l'éducation et de l'insertion professionnelle des jeunes.",
        "domaines_interet_general": [
          "Éducatif",
          "Social"
        ],
        "activite_internationale_prevue_par_statuts": true
      },
      "filiation": [],
      "dirigeants": [
        {
          "nom": "PETIT",
          "prenom": "Jean",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration"
        },
        {
          "nom": "ROUX",
          "prenom": "Sophie",
          "fonction": null,
          "qualite": "Personne exerçant des fonctions de direction"
        }
      ],
      "beneficiaires_effectifs": [
        {
          "nom": "PETIT",
          "prenom": "Jean",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1968-09-05",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Dirigeant d'entreprise",
          "date_entree_fonction": "2021-02-01",
          "date_sortie_fonction": null,
          "fondateur": true,
          "adresse_domiciliation": {
            "adresse_complete": "1 Rue Exemple 75001 Paris",
            "pays": "France"
          }
        },
        {
          "nom": "ROUX",
          "prenom": "Sophie",
          "fonction": null,
          "qualite": "Personne exerçant des fonctions de direction",
          "date_naissance": "1981-04-18",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Directrice de fondation",
          "date_entree_fonction": "2021-02-01",
          "date_sortie_fonction": null,
          "fondateur": false,
          "adresse_domiciliation": {
            "adresse_complete": "5 Rue Exemple 69002 Lyon",
            "pays": "France"
          }
        }
      ],
      "situation_financiere": {
        "annees_subventions_publiques": [],
        "annees_appel_generosite_publique": [],
        "annees_financements_etrangers": []
      },
      "documents": [
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a40",
          "type": "Statuts",
          "nom_original": "Statuts.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a41",
          "type": "Rapport d'activité",
          "nom_original": "Rapport d'activité 2025.pdf",
          "type_mime": "application/pdf",
          "taille": 121000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a42",
          "type": "Comptes",
          "nom_original": "Comptes annuels 2025.pdf",
          "type_mime": "application/pdf",
          "taille": 122000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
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
    -G -d 'recipient=10000001700010' -d 'context=Contexte+de+la+requ%C3%AAte' -d 'object=Objet+de+la+requ%C3%AAte' \
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/fondations/075-fe-00117-05"
  ```

  </p>
  </details>
* [200_frup.yaml](200_frup.yaml)

  Status `200`

  Fondation reconnue d'utilité publique (FRUP), appelée par identifiant RNF

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "siren_or_siret_or_rnf": "075-frup-00194-01"
  }
  ```

  </p>
  </details>

  <details><summary>Réponse API</summary>
  <p>

  ```json
  {
    "data": {
      "identifiants": {
        "rnf": "075-FRUP-00194-01",
        "siren": "784308934",
        "siret_siege": "78430893400016"
      },
      "identite": {
        "type_fondation": "FRUP",
        "nom": "MAISON DE LA CHIMIE",
        "etat": {
          "statut": "Active",
          "date_effet": "1928-08-12"
        },
        "date_creation": "1928-08-12",
        "duree": {
          "determinee": false,
          "date_terme": null
        },
        "cloture_exercice": {
          "mois": 12,
          "jour": 31
        },
        "adresse_siege": {
          "adresse_complete": "28 Rue Saint-Dominique 75007 Paris",
          "numero_voie": "28",
          "libelle_voie": "Rue Saint-Dominique",
          "code_insee": "75107",
          "code_postal": "75007",
          "commune": "Paris 7e Arrondissement",
          "pays": "France"
        },
        "courriel": "contact@fondation-exemple.fr",
        "telephone": "+33123456789"
      },
      "service_instructeur": {
        "code": "75",
        "libelle": "Paris"
      },
      "activites": {
        "objet": "L'aménagement et l'entretien d'un immeuble destiné à permettre la jouissance de locaux et de salles de réunions aux organismes de chimie pure et appliquée, en vue de contribuer à l'avancement de la science chimique et au développement de ses applications.",
        "domaines_interet_general": [
          "Scientifique"
        ],
        "activite_internationale_prevue_par_statuts": false
      },
      "filiation": [],
      "dirigeants": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration"
        },
        {
          "nom": "MARTIN",
          "prenom": "Paul",
          "fonction": "Trésorier",
          "qualite": "Membre du conseil d'administration"
        }
      ],
      "beneficiaires_effectifs": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1962-03-14",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Cadre",
          "date_entree_fonction": "2019-06-20",
          "date_sortie_fonction": null,
          "fondateur": false,
          "adresse_domiciliation": {
            "adresse_complete": "1 Rue Exemple 75001 Paris",
            "pays": "France"
          }
        },
        {
          "nom": "MARTIN",
          "prenom": "Paul",
          "fonction": "Trésorier",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1970-11-02",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Expert-comptable",
          "date_entree_fonction": "2019-06-20",
          "date_sortie_fonction": null,
          "fondateur": false,
          "adresse_domiciliation": {
            "adresse_complete": "8 Avenue Exemple 75015 Paris",
            "pays": "France"
          }
        },
        {
          "nom": "BERNARD",
          "prenom": "Claire",
          "fonction": "Administrateur",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1955-07-21",
          "nationalite": "Belgique",
          "pays_residence": "Belgique",
          "profession": "Chimiste",
          "date_entree_fonction": "2012-01-10",
          "date_sortie_fonction": "2022-12-31",
          "fondateur": true,
          "adresse_domiciliation": {
            "adresse_complete": "12 Rue Exemple 1000 Bruxelles",
            "pays": "Belgique"
          }
        }
      ],
      "situation_financiere": {
        "annees_subventions_publiques": [
          2024,
          2025
        ],
        "annees_appel_generosite_publique": [
          2024
        ],
        "annees_financements_etrangers": []
      },
      "documents": [
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a40",
          "type": "Statuts",
          "nom_original": "Statuts.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a41",
          "type": "Règlement intérieur",
          "nom_original": "Règlement intérieur.pdf",
          "type_mime": "application/pdf",
          "taille": 121000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a42",
          "type": "Rapport d'activité",
          "nom_original": "Rapport d'activité 2025.pdf",
          "type_mime": "application/pdf",
          "taille": 122000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a43",
          "type": "Comptes",
          "nom_original": "Comptes annuels 2025.pdf",
          "type_mime": "application/pdf",
          "taille": 123000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a44",
          "type": "Procès verbal",
          "nom_original": "PV conseil 2024.pdf",
          "type_mime": "application/pdf",
          "taille": 124000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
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
    -G -d 'recipient=10000001700010' -d 'context=Contexte+de+la+requ%C3%AAte' -d 'object=Objet+de+la+requ%C3%AAte' \
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/fondations/075-frup-00194-01"
  ```

  </p>
  </details>
* [200_frup_by_siren.yaml](200_frup_by_siren.yaml)

  Status `200`

  Fondation reconnue d'utilité publique (FRUP), appelée par SIREN

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "siren_or_siret_or_rnf": "784308934"
  }
  ```

  </p>
  </details>

  <details><summary>Réponse API</summary>
  <p>

  ```json
  {
    "data": {
      "identifiants": {
        "rnf": "075-FRUP-00194-01",
        "siren": "784308934",
        "siret_siege": "78430893400016"
      },
      "identite": {
        "type_fondation": "FRUP",
        "nom": "MAISON DE LA CHIMIE",
        "etat": {
          "statut": "Active",
          "date_effet": "1928-08-12"
        },
        "date_creation": "1928-08-12",
        "duree": {
          "determinee": false,
          "date_terme": null
        },
        "cloture_exercice": {
          "mois": 12,
          "jour": 31
        },
        "adresse_siege": {
          "adresse_complete": "28 Rue Saint-Dominique 75007 Paris",
          "numero_voie": "28",
          "libelle_voie": "Rue Saint-Dominique",
          "code_insee": "75107",
          "code_postal": "75007",
          "commune": "Paris 7e Arrondissement",
          "pays": "France"
        },
        "courriel": "contact@fondation-exemple.fr",
        "telephone": "+33123456789"
      },
      "service_instructeur": {
        "code": "75",
        "libelle": "Paris"
      },
      "activites": {
        "objet": "L'aménagement et l'entretien d'un immeuble destiné à permettre la jouissance de locaux et de salles de réunions aux organismes de chimie pure et appliquée, en vue de contribuer à l'avancement de la science chimique et au développement de ses applications.",
        "domaines_interet_general": [
          "Scientifique"
        ],
        "activite_internationale_prevue_par_statuts": false
      },
      "filiation": [],
      "dirigeants": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration"
        },
        {
          "nom": "MARTIN",
          "prenom": "Paul",
          "fonction": "Trésorier",
          "qualite": "Membre du conseil d'administration"
        }
      ],
      "beneficiaires_effectifs": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1962-03-14",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Cadre",
          "date_entree_fonction": "2019-06-20",
          "date_sortie_fonction": null,
          "fondateur": false,
          "adresse_domiciliation": {
            "adresse_complete": "1 Rue Exemple 75001 Paris",
            "pays": "France"
          }
        },
        {
          "nom": "MARTIN",
          "prenom": "Paul",
          "fonction": "Trésorier",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1970-11-02",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Expert-comptable",
          "date_entree_fonction": "2019-06-20",
          "date_sortie_fonction": null,
          "fondateur": false,
          "adresse_domiciliation": {
            "adresse_complete": "8 Avenue Exemple 75015 Paris",
            "pays": "France"
          }
        },
        {
          "nom": "BERNARD",
          "prenom": "Claire",
          "fonction": "Administrateur",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1955-07-21",
          "nationalite": "Belgique",
          "pays_residence": "Belgique",
          "profession": "Chimiste",
          "date_entree_fonction": "2012-01-10",
          "date_sortie_fonction": "2022-12-31",
          "fondateur": true,
          "adresse_domiciliation": {
            "adresse_complete": "12 Rue Exemple 1000 Bruxelles",
            "pays": "Belgique"
          }
        }
      ],
      "situation_financiere": {
        "annees_subventions_publiques": [
          2024,
          2025
        ],
        "annees_appel_generosite_publique": [
          2024
        ],
        "annees_financements_etrangers": []
      },
      "documents": [
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a40",
          "type": "Statuts",
          "nom_original": "Statuts.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a41",
          "type": "Règlement intérieur",
          "nom_original": "Règlement intérieur.pdf",
          "type_mime": "application/pdf",
          "taille": 121000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a42",
          "type": "Rapport d'activité",
          "nom_original": "Rapport d'activité 2025.pdf",
          "type_mime": "application/pdf",
          "taille": 122000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a43",
          "type": "Comptes",
          "nom_original": "Comptes annuels 2025.pdf",
          "type_mime": "application/pdf",
          "taille": 123000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a44",
          "type": "Procès verbal",
          "nom_original": "PV conseil 2024.pdf",
          "type_mime": "application/pdf",
          "taille": 124000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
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
    -G -d 'recipient=10000001700010' -d 'context=Contexte+de+la+requ%C3%AAte' -d 'object=Objet+de+la+requ%C3%AAte' \
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/fondations/784308934"
  ```

  </p>
  </details>
* [200_frup_by_siret.yaml](200_frup_by_siret.yaml)

  Status `200`

  Fondation reconnue d'utilité publique (FRUP), appelée par SIRET

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "siren_or_siret_or_rnf": "78430893400016"
  }
  ```

  </p>
  </details>

  <details><summary>Réponse API</summary>
  <p>

  ```json
  {
    "data": {
      "identifiants": {
        "rnf": "075-FRUP-00194-01",
        "siren": "784308934",
        "siret_siege": "78430893400016"
      },
      "identite": {
        "type_fondation": "FRUP",
        "nom": "MAISON DE LA CHIMIE",
        "etat": {
          "statut": "Active",
          "date_effet": "1928-08-12"
        },
        "date_creation": "1928-08-12",
        "duree": {
          "determinee": false,
          "date_terme": null
        },
        "cloture_exercice": {
          "mois": 12,
          "jour": 31
        },
        "adresse_siege": {
          "adresse_complete": "28 Rue Saint-Dominique 75007 Paris",
          "numero_voie": "28",
          "libelle_voie": "Rue Saint-Dominique",
          "code_insee": "75107",
          "code_postal": "75007",
          "commune": "Paris 7e Arrondissement",
          "pays": "France"
        },
        "courriel": "contact@fondation-exemple.fr",
        "telephone": "+33123456789"
      },
      "service_instructeur": {
        "code": "75",
        "libelle": "Paris"
      },
      "activites": {
        "objet": "L'aménagement et l'entretien d'un immeuble destiné à permettre la jouissance de locaux et de salles de réunions aux organismes de chimie pure et appliquée, en vue de contribuer à l'avancement de la science chimique et au développement de ses applications.",
        "domaines_interet_general": [
          "Scientifique"
        ],
        "activite_internationale_prevue_par_statuts": false
      },
      "filiation": [],
      "dirigeants": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration"
        },
        {
          "nom": "MARTIN",
          "prenom": "Paul",
          "fonction": "Trésorier",
          "qualite": "Membre du conseil d'administration"
        }
      ],
      "beneficiaires_effectifs": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1962-03-14",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Cadre",
          "date_entree_fonction": "2019-06-20",
          "date_sortie_fonction": null,
          "fondateur": false,
          "adresse_domiciliation": {
            "adresse_complete": "1 Rue Exemple 75001 Paris",
            "pays": "France"
          }
        },
        {
          "nom": "MARTIN",
          "prenom": "Paul",
          "fonction": "Trésorier",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1970-11-02",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Expert-comptable",
          "date_entree_fonction": "2019-06-20",
          "date_sortie_fonction": null,
          "fondateur": false,
          "adresse_domiciliation": {
            "adresse_complete": "8 Avenue Exemple 75015 Paris",
            "pays": "France"
          }
        },
        {
          "nom": "BERNARD",
          "prenom": "Claire",
          "fonction": "Administrateur",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1955-07-21",
          "nationalite": "Belgique",
          "pays_residence": "Belgique",
          "profession": "Chimiste",
          "date_entree_fonction": "2012-01-10",
          "date_sortie_fonction": "2022-12-31",
          "fondateur": true,
          "adresse_domiciliation": {
            "adresse_complete": "12 Rue Exemple 1000 Bruxelles",
            "pays": "Belgique"
          }
        }
      ],
      "situation_financiere": {
        "annees_subventions_publiques": [
          2024,
          2025
        ],
        "annees_appel_generosite_publique": [
          2024
        ],
        "annees_financements_etrangers": []
      },
      "documents": [
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a40",
          "type": "Statuts",
          "nom_original": "Statuts.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a41",
          "type": "Règlement intérieur",
          "nom_original": "Règlement intérieur.pdf",
          "type_mime": "application/pdf",
          "taille": 121000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a42",
          "type": "Rapport d'activité",
          "nom_original": "Rapport d'activité 2025.pdf",
          "type_mime": "application/pdf",
          "taille": 122000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a43",
          "type": "Comptes",
          "nom_original": "Comptes annuels 2025.pdf",
          "type_mime": "application/pdf",
          "taille": 123000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a44",
          "type": "Procès verbal",
          "nom_original": "PV conseil 2024.pdf",
          "type_mime": "application/pdf",
          "taille": 124000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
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
    -G -d 'recipient=10000001700010' -d 'context=Contexte+de+la+requ%C3%AAte' -d 'object=Objet+de+la+requ%C3%AAte' \
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/fondations/78430893400016"
  ```

  </p>
  </details>
* [200_frup_issue_transformation.yaml](200_frup_issue_transformation.yaml)

  Status `200`

  Fondation reconnue d'utilité publique (FRUP) issue de la transformation d'une association

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "siren_or_siret_or_rnf": "075-frup-00301-05"
  }
  ```

  </p>
  </details>

  <details><summary>Réponse API</summary>
  <p>

  ```json
  {
    "data": {
      "identifiants": {
        "rnf": "075-FRUP-00301-05",
        "siren": null,
        "siret_siege": null
      },
      "identite": {
        "type_fondation": "FRUP",
        "nom": "FONDATION EXEMPLE ISSUE D'UNE ASSOCIATION",
        "etat": {
          "statut": "Active",
          "date_effet": "2026-06-20"
        },
        "date_creation": "2026-06-20",
        "duree": {
          "determinee": false,
          "date_terme": null
        },
        "cloture_exercice": {
          "mois": 6,
          "jour": 30
        },
        "adresse_siege": {
          "adresse_complete": "12 Boulevard Exemple 75011 Paris",
          "numero_voie": "12",
          "libelle_voie": "Boulevard Exemple",
          "code_insee": "75111",
          "code_postal": "75011",
          "commune": "Paris 11e Arrondissement",
          "pays": "France"
        },
        "courriel": "contact@fondation-exemple.fr",
        "telephone": "+33102030405"
      },
      "service_instructeur": {
        "code": "75",
        "libelle": "Paris"
      },
      "activites": {
        "objet": "Soutenir la diffusion de la culture scientifique auprès des jeunes publics.",
        "domaines_interet_general": [
          "Diffusion de la culture, de la langue et des connaissances scientifiques françaises",
          "Éducatif"
        ],
        "activite_internationale_prevue_par_statuts": false
      },
      "filiation": [
        {
          "type_operation": "Transformation",
          "identifiant": "W751000001"
        }
      ],
      "dirigeants": [
        {
          "nom": "LEROY",
          "prenom": "Anne",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration"
        }
      ],
      "beneficiaires_effectifs": [
        {
          "nom": "LEROY",
          "prenom": "Anne",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1959-12-01",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Médecin",
          "date_entree_fonction": "2020-09-15",
          "date_sortie_fonction": null,
          "fondateur": true,
          "adresse_domiciliation": {
            "adresse_complete": "3 Place Exemple 75004 Paris",
            "pays": "France"
          }
        }
      ],
      "situation_financiere": {
        "annees_subventions_publiques": [
          2025
        ],
        "annees_appel_generosite_publique": [],
        "annees_financements_etrangers": []
      },
      "documents": [
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a40",
          "type": "Statuts",
          "nom_original": "Statuts.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a41",
          "type": "Règlement intérieur",
          "nom_original": "Règlement intérieur.pdf",
          "type_mime": "application/pdf",
          "taille": 121000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a42",
          "type": "Rapport d'activité",
          "nom_original": "Rapport d'activité 2025.pdf",
          "type_mime": "application/pdf",
          "taille": 122000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a43",
          "type": "Comptes",
          "nom_original": "Comptes annuels 2025.pdf",
          "type_mime": "application/pdf",
          "taille": 123000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "7e7867b6-8fe0-11f1-a424-f28dce965a44",
          "type": "Procès verbal",
          "nom_original": "PV conseil 2024.pdf",
          "type_mime": "application/pdf",
          "taille": 124000,
          "date_effet": "2025-06-30",
          "date_depot": "2026-06-24",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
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
    -G -d 'recipient=10000001700010' -d 'context=Contexte+de+la+requ%C3%AAte' -d 'object=Objet+de+la+requ%C3%AAte' \
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/fondations/075-frup-00301-05"
  ```

  </p>
  </details>
* [404.yaml](404.yaml)

  Status `404`

  Fondation non trouvée

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "siren_or_siret_or_rnf": "099-fdd-99999-99"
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
        "code": "44003",
        "title": "Entité non trouvée",
        "detail": "Le ou les paramètre(s) d'entrée n'existent pas, ne sont pas connus, ou ne comportent aucune information pour cet appel. Veuillez vérifier que votre recherche est couverte par le périmètre de l'API.",
        "meta": {
          "provider": "SIAF"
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
    -G -d 'recipient=10000001700010' -d 'context=Contexte+de+la+requ%C3%AAte' -d 'object=Objet+de+la+requ%C3%AAte' \
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/fondations/099-fdd-99999-99"
  ```

  </p>
  </details>
