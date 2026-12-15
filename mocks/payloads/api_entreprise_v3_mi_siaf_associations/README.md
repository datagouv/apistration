# Données associations
* [200_avec_siret.yaml](200_avec_siret.yaml)

  Status `200`

  Association immatriculée au répertoire Sirene, appelée par identifiant RNA

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "siren_or_siret_or_rna": "W442001747"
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
        "rna": "W442001747",
        "siren": "388916678",
        "siret_siege": "38891667800039"
      },
      "identite": {
        "nom": "COMITE DEPARTEMENTAL DE LA RANDONNEE PEDESTRE DE LOIRE ATLANTIQUE",
        "etat": {
          "statut": "Active",
          "date_effet": "1981-01-16",
          "liquidateur": {
            "nom": null,
            "prenom": null
          }
        },
        "date_creation": "1981-01-16",
        "date_dissolution": null,
        "duree": {
          "determinee": false,
          "date_terme": null
        },
        "cloture_exercice": {
          "jour": 31,
          "mois": 12
        },
        "adresse_siege": {
          "adresse_complete": "19 AV DU CLOS DU CENS 44300 NANTES",
          "complement": null,
          "numero_voie": "19",
          "type_voie": "AV",
          "libelle_voie": "DU CLOS DU CENS",
          "distribution": null,
          "code_insee": "44109",
          "code_postal": "44300",
          "commune": "NANTES"
        },
        "association_etrangere": false,
        "adresse_siege_etranger": null,
        "courriel": "contact@association-exemple.fr",
        "telephone": "+33102030405"
      },
      "service_instructeur": {
        "code": "44",
        "libelle": "Loire-Atlantique"
      },
      "activites": {
        "objet": "Regrouper toutes associations et personnes qui souhaitent developper la randonnee pedestre dans le departement.",
        "objet_social1": {
          "code": "011020",
          "libelle": "Athlétisme (triathlon, pentathlon, footing, jogging)"
        },
        "domaines_interet_general": [
          "Sportif"
        ],
        "activite_internationale_prevue_par_statuts": false
      },
      "periodes_utilite_publique": [
        {
          "date_reconnaissance": "2018-04-10",
          "date_fin": null
        }
      ],
      "periodes_grande_capacite_juridique": [],
      "filiation": [],
      "union": {
        "type": "Fédération",
        "date_entree": "2015-01-01",
        "associations_membres": [
          "W442001748",
          "W442001749"
        ]
      },
      "dirigeants": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration"
        }
      ],
      "beneficiaires_effectifs": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1975-04-12",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Juriste",
          "date_entree_fonction": "2018-06-23",
          "date_sortie_fonction": null,
          "fondateur": false,
          "adresse_domiciliation": {
            "adresse_complete": "20 Rue Exemple 75001 Paris",
            "pays": "France"
          }
        },
        {
          "nom": "MARTIN",
          "prenom": "Paul",
          "fonction": "Trésorier",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1960-01-30",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Comptable",
          "date_entree_fonction": "2010-03-01",
          "date_sortie_fonction": "2021-12-31",
          "fondateur": true,
          "adresse_domiciliation": {
            "adresse_complete": "3 Chemin Exemple 44000 Nantes",
            "pays": "France"
          }
        }
      ],
      "personnes_morales_liees": {
        "fondees": [
          {
            "type": "Association",
            "identifiant": "W442001750",
            "nom": "ASSOCIATION EXEMPLE JEUNES"
          }
        ],
        "siegeant": [
          {
            "type": "Entreprise",
            "identifiant": "98765432100012",
            "nom": "ENTREPRISE EXEMPLE",
            "adresse_complete": "1 Place Exemple 69001 Lyon"
          }
        ]
      },
      "etablissements": [
        {
          "nom": "Antenne de Saint-Nazaire",
          "date_ouverture": "2012-09-01",
          "adresse_complete": "5 Rue Exemple 44600 Saint-Nazaire",
          "siret": null
        }
      ],
      "situation_financiere": {
        "annees_subventions_publiques": [
          2023,
          2024
        ],
        "annees_liberalites": [
          2024
        ],
        "periodes_autorisation_appel_generosite_publique": [
          {
            "date_debut": "2023-01-01",
            "date_fin": "2023-12-31"
          }
        ],
        "comptes_annuels": [
          {
            "annee": 2024,
            "total_actif_immobilise": 120000,
            "fonds_propres": 80000,
            "total_bilan": 250000,
            "concours_publics_subventions_exploitation": 40000,
            "subventions_publiques": 35000,
            "total_produits": 310000,
            "total_charges": 300000,
            "resultat": 10000,
            "observation_commissaire_aux_comptes": false,
            "nature_information_commissaire_aux_comptes": null,
            "detention_parts_societes": false
          }
        ],
        "annees_appel_generosite_publique": [
          2023
        ],
        "appels_generosite_publique": [
          {
            "annee": 2023,
            "montant_ressources": 50000,
            "montant_ressources_appel": 45000,
            "causes": [
              "Sportif"
            ],
            "modalites": [
              "Internet"
            ],
            "objectifs": "Financer les équipements des clubs",
            "motif_declaration": null,
            "collecte_pour_autres_organismes": false
          }
        ],
        "annees_financements_etrangers": [],
        "financements_etrangers": [],
        "activites_internationales": []
      },
      "patrimoine": {
        "liberalites": [
          {
            "annee": 2024,
            "type": "Legs",
            "valeur": 25000
          }
        ],
        "biens_immobiliers": [
          {
            "description": "Local associatif",
            "adresse_complete": "19 Avenue du Clos du Cens 44300 Nantes",
            "valeur": 300000,
            "type_acquisition": "Onéreux",
            "finalite": "Administration"
          }
        ]
      },
      "conformite_comptable": {
        "en_regle": true,
        "exercices_transmis": [
          2023,
          2024
        ]
      },
      "documents": [
        {
          "id": "statuts-1",
          "type": "Statuts",
          "nom_original": "Statuts 2018.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "comptes-2024",
          "type": "Comptes",
          "nom_original": "Comptes 2024.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "pv-ag-2024",
          "type": "Procès verbal",
          "nom_original": "PV AG 2024.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        }
      ]
    },
    "links": {},
    "meta": {
      "date_derniere_mise_a_jour": "2026-04-27"
    }
  }
  ```

  </p>
  </details>

  <details><summary>Commande cURL</summary>
  <p>

  ```bash
  curl -H "Authorization: Bearer $token" \
    -G -d 'recipient=10000001700010' -d 'context=Contexte+de+la+requ%C3%AAte' -d 'object=Objet+de+la+requ%C3%AAte' \
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/associations/W442001747"
  ```

  </p>
  </details>
* [200_avec_siret_by_siren.yaml](200_avec_siret_by_siren.yaml)

  Status `200`

  Association immatriculée au répertoire Sirene, appelée par SIREN

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "siren_or_siret_or_rna": "388916678"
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
        "rna": "W442001747",
        "siren": "388916678",
        "siret_siege": "38891667800039"
      },
      "identite": {
        "nom": "COMITE DEPARTEMENTAL DE LA RANDONNEE PEDESTRE DE LOIRE ATLANTIQUE",
        "etat": {
          "statut": "Active",
          "date_effet": "1981-01-16",
          "liquidateur": {
            "nom": null,
            "prenom": null
          }
        },
        "date_creation": "1981-01-16",
        "date_dissolution": null,
        "duree": {
          "determinee": false,
          "date_terme": null
        },
        "cloture_exercice": {
          "jour": 31,
          "mois": 12
        },
        "adresse_siege": {
          "adresse_complete": "19 AV DU CLOS DU CENS 44300 NANTES",
          "complement": null,
          "numero_voie": "19",
          "type_voie": "AV",
          "libelle_voie": "DU CLOS DU CENS",
          "distribution": null,
          "code_insee": "44109",
          "code_postal": "44300",
          "commune": "NANTES"
        },
        "association_etrangere": false,
        "adresse_siege_etranger": null,
        "courriel": "contact@association-exemple.fr",
        "telephone": "+33102030405"
      },
      "service_instructeur": {
        "code": "44",
        "libelle": "Loire-Atlantique"
      },
      "activites": {
        "objet": "Regrouper toutes associations et personnes qui souhaitent developper la randonnee pedestre dans le departement.",
        "objet_social1": {
          "code": "011020",
          "libelle": "Athlétisme (triathlon, pentathlon, footing, jogging)"
        },
        "domaines_interet_general": [
          "Sportif"
        ],
        "activite_internationale_prevue_par_statuts": false
      },
      "periodes_utilite_publique": [
        {
          "date_reconnaissance": "2018-04-10",
          "date_fin": null
        }
      ],
      "periodes_grande_capacite_juridique": [],
      "filiation": [],
      "union": {
        "type": "Fédération",
        "date_entree": "2015-01-01",
        "associations_membres": [
          "W442001748",
          "W442001749"
        ]
      },
      "dirigeants": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration"
        }
      ],
      "beneficiaires_effectifs": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1975-04-12",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Juriste",
          "date_entree_fonction": "2018-06-23",
          "date_sortie_fonction": null,
          "fondateur": false,
          "adresse_domiciliation": {
            "adresse_complete": "20 Rue Exemple 75001 Paris",
            "pays": "France"
          }
        },
        {
          "nom": "MARTIN",
          "prenom": "Paul",
          "fonction": "Trésorier",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1960-01-30",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Comptable",
          "date_entree_fonction": "2010-03-01",
          "date_sortie_fonction": "2021-12-31",
          "fondateur": true,
          "adresse_domiciliation": {
            "adresse_complete": "3 Chemin Exemple 44000 Nantes",
            "pays": "France"
          }
        }
      ],
      "personnes_morales_liees": {
        "fondees": [
          {
            "type": "Association",
            "identifiant": "W442001750",
            "nom": "ASSOCIATION EXEMPLE JEUNES"
          }
        ],
        "siegeant": [
          {
            "type": "Entreprise",
            "identifiant": "98765432100012",
            "nom": "ENTREPRISE EXEMPLE",
            "adresse_complete": "1 Place Exemple 69001 Lyon"
          }
        ]
      },
      "etablissements": [
        {
          "nom": "Antenne de Saint-Nazaire",
          "date_ouverture": "2012-09-01",
          "adresse_complete": "5 Rue Exemple 44600 Saint-Nazaire",
          "siret": null
        }
      ],
      "situation_financiere": {
        "annees_subventions_publiques": [
          2023,
          2024
        ],
        "annees_liberalites": [
          2024
        ],
        "periodes_autorisation_appel_generosite_publique": [
          {
            "date_debut": "2023-01-01",
            "date_fin": "2023-12-31"
          }
        ],
        "comptes_annuels": [
          {
            "annee": 2024,
            "total_actif_immobilise": 120000,
            "fonds_propres": 80000,
            "total_bilan": 250000,
            "concours_publics_subventions_exploitation": 40000,
            "subventions_publiques": 35000,
            "total_produits": 310000,
            "total_charges": 300000,
            "resultat": 10000,
            "observation_commissaire_aux_comptes": false,
            "nature_information_commissaire_aux_comptes": null,
            "detention_parts_societes": false
          }
        ],
        "annees_appel_generosite_publique": [
          2023
        ],
        "appels_generosite_publique": [
          {
            "annee": 2023,
            "montant_ressources": 50000,
            "montant_ressources_appel": 45000,
            "causes": [
              "Sportif"
            ],
            "modalites": [
              "Internet"
            ],
            "objectifs": "Financer les équipements des clubs",
            "motif_declaration": null,
            "collecte_pour_autres_organismes": false
          }
        ],
        "annees_financements_etrangers": [],
        "financements_etrangers": [],
        "activites_internationales": []
      },
      "patrimoine": {
        "liberalites": [
          {
            "annee": 2024,
            "type": "Legs",
            "valeur": 25000
          }
        ],
        "biens_immobiliers": [
          {
            "description": "Local associatif",
            "adresse_complete": "19 Avenue du Clos du Cens 44300 Nantes",
            "valeur": 300000,
            "type_acquisition": "Onéreux",
            "finalite": "Administration"
          }
        ]
      },
      "conformite_comptable": {
        "en_regle": true,
        "exercices_transmis": [
          2023,
          2024
        ]
      },
      "documents": [
        {
          "id": "statuts-1",
          "type": "Statuts",
          "nom_original": "Statuts 2018.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "comptes-2024",
          "type": "Comptes",
          "nom_original": "Comptes 2024.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "pv-ag-2024",
          "type": "Procès verbal",
          "nom_original": "PV AG 2024.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        }
      ]
    },
    "links": {},
    "meta": {
      "date_derniere_mise_a_jour": "2026-04-27"
    }
  }
  ```

  </p>
  </details>

  <details><summary>Commande cURL</summary>
  <p>

  ```bash
  curl -H "Authorization: Bearer $token" \
    -G -d 'recipient=10000001700010' -d 'context=Contexte+de+la+requ%C3%AAte' -d 'object=Objet+de+la+requ%C3%AAte' \
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/associations/388916678"
  ```

  </p>
  </details>
* [200_avec_siret_by_siret.yaml](200_avec_siret_by_siret.yaml)

  Status `200`

  Association immatriculée au répertoire Sirene, appelée par SIRET

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "siren_or_siret_or_rna": "38891667800039"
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
        "rna": "W442001747",
        "siren": "388916678",
        "siret_siege": "38891667800039"
      },
      "identite": {
        "nom": "COMITE DEPARTEMENTAL DE LA RANDONNEE PEDESTRE DE LOIRE ATLANTIQUE",
        "etat": {
          "statut": "Active",
          "date_effet": "1981-01-16",
          "liquidateur": {
            "nom": null,
            "prenom": null
          }
        },
        "date_creation": "1981-01-16",
        "date_dissolution": null,
        "duree": {
          "determinee": false,
          "date_terme": null
        },
        "cloture_exercice": {
          "jour": 31,
          "mois": 12
        },
        "adresse_siege": {
          "adresse_complete": "19 AV DU CLOS DU CENS 44300 NANTES",
          "complement": null,
          "numero_voie": "19",
          "type_voie": "AV",
          "libelle_voie": "DU CLOS DU CENS",
          "distribution": null,
          "code_insee": "44109",
          "code_postal": "44300",
          "commune": "NANTES"
        },
        "association_etrangere": false,
        "adresse_siege_etranger": null,
        "courriel": "contact@association-exemple.fr",
        "telephone": "+33102030405"
      },
      "service_instructeur": {
        "code": "44",
        "libelle": "Loire-Atlantique"
      },
      "activites": {
        "objet": "Regrouper toutes associations et personnes qui souhaitent developper la randonnee pedestre dans le departement.",
        "objet_social1": {
          "code": "011020",
          "libelle": "Athlétisme (triathlon, pentathlon, footing, jogging)"
        },
        "domaines_interet_general": [
          "Sportif"
        ],
        "activite_internationale_prevue_par_statuts": false
      },
      "periodes_utilite_publique": [
        {
          "date_reconnaissance": "2018-04-10",
          "date_fin": null
        }
      ],
      "periodes_grande_capacite_juridique": [],
      "filiation": [],
      "union": {
        "type": "Fédération",
        "date_entree": "2015-01-01",
        "associations_membres": [
          "W442001748",
          "W442001749"
        ]
      },
      "dirigeants": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration"
        }
      ],
      "beneficiaires_effectifs": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1975-04-12",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Juriste",
          "date_entree_fonction": "2018-06-23",
          "date_sortie_fonction": null,
          "fondateur": false,
          "adresse_domiciliation": {
            "adresse_complete": "20 Rue Exemple 75001 Paris",
            "pays": "France"
          }
        },
        {
          "nom": "MARTIN",
          "prenom": "Paul",
          "fonction": "Trésorier",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1960-01-30",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Comptable",
          "date_entree_fonction": "2010-03-01",
          "date_sortie_fonction": "2021-12-31",
          "fondateur": true,
          "adresse_domiciliation": {
            "adresse_complete": "3 Chemin Exemple 44000 Nantes",
            "pays": "France"
          }
        }
      ],
      "personnes_morales_liees": {
        "fondees": [
          {
            "type": "Association",
            "identifiant": "W442001750",
            "nom": "ASSOCIATION EXEMPLE JEUNES"
          }
        ],
        "siegeant": [
          {
            "type": "Entreprise",
            "identifiant": "98765432100012",
            "nom": "ENTREPRISE EXEMPLE",
            "adresse_complete": "1 Place Exemple 69001 Lyon"
          }
        ]
      },
      "etablissements": [
        {
          "nom": "Antenne de Saint-Nazaire",
          "date_ouverture": "2012-09-01",
          "adresse_complete": "5 Rue Exemple 44600 Saint-Nazaire",
          "siret": null
        }
      ],
      "situation_financiere": {
        "annees_subventions_publiques": [
          2023,
          2024
        ],
        "annees_liberalites": [
          2024
        ],
        "periodes_autorisation_appel_generosite_publique": [
          {
            "date_debut": "2023-01-01",
            "date_fin": "2023-12-31"
          }
        ],
        "comptes_annuels": [
          {
            "annee": 2024,
            "total_actif_immobilise": 120000,
            "fonds_propres": 80000,
            "total_bilan": 250000,
            "concours_publics_subventions_exploitation": 40000,
            "subventions_publiques": 35000,
            "total_produits": 310000,
            "total_charges": 300000,
            "resultat": 10000,
            "observation_commissaire_aux_comptes": false,
            "nature_information_commissaire_aux_comptes": null,
            "detention_parts_societes": false
          }
        ],
        "annees_appel_generosite_publique": [
          2023
        ],
        "appels_generosite_publique": [
          {
            "annee": 2023,
            "montant_ressources": 50000,
            "montant_ressources_appel": 45000,
            "causes": [
              "Sportif"
            ],
            "modalites": [
              "Internet"
            ],
            "objectifs": "Financer les équipements des clubs",
            "motif_declaration": null,
            "collecte_pour_autres_organismes": false
          }
        ],
        "annees_financements_etrangers": [],
        "financements_etrangers": [],
        "activites_internationales": []
      },
      "patrimoine": {
        "liberalites": [
          {
            "annee": 2024,
            "type": "Legs",
            "valeur": 25000
          }
        ],
        "biens_immobiliers": [
          {
            "description": "Local associatif",
            "adresse_complete": "19 Avenue du Clos du Cens 44300 Nantes",
            "valeur": 300000,
            "type_acquisition": "Onéreux",
            "finalite": "Administration"
          }
        ]
      },
      "conformite_comptable": {
        "en_regle": true,
        "exercices_transmis": [
          2023,
          2024
        ]
      },
      "documents": [
        {
          "id": "statuts-1",
          "type": "Statuts",
          "nom_original": "Statuts 2018.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "comptes-2024",
          "type": "Comptes",
          "nom_original": "Comptes 2024.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "pv-ag-2024",
          "type": "Procès verbal",
          "nom_original": "PV AG 2024.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        }
      ]
    },
    "links": {},
    "meta": {
      "date_derniere_mise_a_jour": "2026-04-27"
    }
  }
  ```

  </p>
  </details>

  <details><summary>Commande cURL</summary>
  <p>

  ```bash
  curl -H "Authorization: Bearer $token" \
    -G -d 'recipient=10000001700010' -d 'context=Contexte+de+la+requ%C3%AAte' -d 'object=Objet+de+la+requ%C3%AAte' \
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/associations/38891667800039"
  ```

  </p>
  </details>
* [200_dissoute.yaml](200_dissoute.yaml)

  Status `200`

  Association dissoute

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "siren_or_siret_or_rna": "W212001234"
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
        "rna": "W212001234",
        "siren": "512345670",
        "siret_siege": "51234567000018"
      },
      "identite": {
        "nom": "ASSOCIATION BOURGUIGNONNE POUR LE PATRIMOINE",
        "etat": {
          "statut": "Dissoute",
          "date_effet": "2024-11-08",
          "liquidateur": {
            "nom": "DURAND",
            "prenom": "Jean"
          }
        },
        "date_creation": "1998-02-11",
        "date_dissolution": "2024-11-08",
        "duree": {
          "determinee": false,
          "date_terme": null
        },
        "cloture_exercice": {
          "jour": 31,
          "mois": 12
        },
        "adresse_siege": {
          "adresse_complete": "12 PLACE DE LA MAIRIE 21000 DIJON",
          "complement": null,
          "numero_voie": "12",
          "type_voie": "PL",
          "libelle_voie": "DE LA MAIRIE",
          "distribution": null,
          "code_insee": "21231",
          "code_postal": "21000",
          "commune": "DIJON"
        },
        "association_etrangere": false,
        "adresse_siege_etranger": null,
        "courriel": null,
        "telephone": null
      },
      "service_instructeur": {
        "code": "21",
        "libelle": "Côte-d'Or"
      },
      "activites": {
        "objet": "Etudier, faire connaitre et mettre en valeur le patrimoine bati et naturel de la region bourguignonne.",
        "objet_social1": {
          "code": "006000",
          "libelle": "Culture et pratiques artistiques"
        },
        "domaines_interet_general": [
          "Sportif"
        ],
        "activite_internationale_prevue_par_statuts": false
      },
      "periodes_utilite_publique": [
        {
          "date_reconnaissance": "2018-04-10",
          "date_fin": null
        }
      ],
      "periodes_grande_capacite_juridique": [],
      "filiation": [],
      "union": {
        "type": "Fédération",
        "date_entree": "2015-01-01",
        "associations_membres": [
          "W442001748",
          "W442001749"
        ]
      },
      "dirigeants": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration"
        }
      ],
      "beneficiaires_effectifs": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1975-04-12",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Juriste",
          "date_entree_fonction": "2018-06-23",
          "date_sortie_fonction": null,
          "fondateur": false,
          "adresse_domiciliation": {
            "adresse_complete": "20 Rue Exemple 75001 Paris",
            "pays": "France"
          }
        },
        {
          "nom": "MARTIN",
          "prenom": "Paul",
          "fonction": "Trésorier",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1960-01-30",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Comptable",
          "date_entree_fonction": "2010-03-01",
          "date_sortie_fonction": "2021-12-31",
          "fondateur": true,
          "adresse_domiciliation": {
            "adresse_complete": "3 Chemin Exemple 44000 Nantes",
            "pays": "France"
          }
        }
      ],
      "personnes_morales_liees": {
        "fondees": [
          {
            "type": "Association",
            "identifiant": "W442001750",
            "nom": "ASSOCIATION EXEMPLE JEUNES"
          }
        ],
        "siegeant": [
          {
            "type": "Entreprise",
            "identifiant": "98765432100012",
            "nom": "ENTREPRISE EXEMPLE",
            "adresse_complete": "1 Place Exemple 69001 Lyon"
          }
        ]
      },
      "etablissements": [
        {
          "nom": "Antenne de Saint-Nazaire",
          "date_ouverture": "2012-09-01",
          "adresse_complete": "5 Rue Exemple 44600 Saint-Nazaire",
          "siret": null
        }
      ],
      "situation_financiere": {
        "annees_subventions_publiques": [
          2023,
          2024
        ],
        "annees_liberalites": [
          2024
        ],
        "periodes_autorisation_appel_generosite_publique": [
          {
            "date_debut": "2023-01-01",
            "date_fin": "2023-12-31"
          }
        ],
        "comptes_annuels": [
          {
            "annee": 2024,
            "total_actif_immobilise": 120000,
            "fonds_propres": 80000,
            "total_bilan": 250000,
            "concours_publics_subventions_exploitation": 40000,
            "subventions_publiques": 35000,
            "total_produits": 310000,
            "total_charges": 300000,
            "resultat": 10000,
            "observation_commissaire_aux_comptes": false,
            "nature_information_commissaire_aux_comptes": null,
            "detention_parts_societes": false
          }
        ],
        "annees_appel_generosite_publique": [
          2023
        ],
        "appels_generosite_publique": [
          {
            "annee": 2023,
            "montant_ressources": 50000,
            "montant_ressources_appel": 45000,
            "causes": [
              "Sportif"
            ],
            "modalites": [
              "Internet"
            ],
            "objectifs": "Financer les équipements des clubs",
            "motif_declaration": null,
            "collecte_pour_autres_organismes": false
          }
        ],
        "annees_financements_etrangers": [],
        "financements_etrangers": [],
        "activites_internationales": []
      },
      "patrimoine": {
        "liberalites": [
          {
            "annee": 2024,
            "type": "Legs",
            "valeur": 25000
          }
        ],
        "biens_immobiliers": [
          {
            "description": "Local associatif",
            "adresse_complete": "19 Avenue du Clos du Cens 44300 Nantes",
            "valeur": 300000,
            "type_acquisition": "Onéreux",
            "finalite": "Administration"
          }
        ]
      },
      "conformite_comptable": {
        "en_regle": true,
        "exercices_transmis": [
          2023,
          2024
        ]
      },
      "documents": [
        {
          "id": "statuts-1",
          "type": "Statuts",
          "nom_original": "Statuts 2018.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "comptes-2024",
          "type": "Comptes",
          "nom_original": "Comptes 2024.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "pv-ag-2024",
          "type": "Procès verbal",
          "nom_original": "PV AG 2024.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        }
      ]
    },
    "links": {},
    "meta": {
      "date_derniere_mise_a_jour": "2024-11-23"
    }
  }
  ```

  </p>
  </details>

  <details><summary>Commande cURL</summary>
  <p>

  ```bash
  curl -H "Authorization: Bearer $token" \
    -G -d 'recipient=10000001700010' -d 'context=Contexte+de+la+requ%C3%AAte' -d 'object=Objet+de+la+requ%C3%AAte' \
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/associations/W212001234"
  ```

  </p>
  </details>
* [200_sans_siret.yaml](200_sans_siret.yaml)

  Status `200`

  Association sans SIRET, accessible uniquement par identifiant RNA

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "siren_or_siret_or_rna": "W224002133"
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
        "rna": "W224002133",
        "siren": null,
        "siret_siege": null
      },
      "identite": {
        "nom": "DEPRESSIFS ANONYMES FRANCE",
        "etat": {
          "statut": "Active",
          "date_effet": "2008-04-10",
          "liquidateur": {
            "nom": null,
            "prenom": null
          }
        },
        "date_creation": "2008-04-10",
        "date_dissolution": null,
        "duree": {
          "determinee": false,
          "date_terme": null
        },
        "cloture_exercice": {
          "jour": 31,
          "mois": 12
        },
        "adresse_siege": {
          "adresse_complete": "1 RUE DE LA REPUBLIQUE 22950 TREGUEUX",
          "complement": "MAIRIE",
          "numero_voie": "1",
          "type_voie": "RUE",
          "libelle_voie": "DE LA REPUBLIQUE",
          "distribution": null,
          "code_insee": "22360",
          "code_postal": "22950",
          "commune": "TREGUEUX"
        },
        "association_etrangere": false,
        "adresse_siege_etranger": null,
        "courriel": null,
        "telephone": null
      },
      "service_instructeur": {
        "code": "22",
        "libelle": "Côtes-d'Armor"
      },
      "activites": {
        "objet": "1) d'assurer la representation et de gerer les services d'interet commun de l'ensemble des groupes locaux, qui appliquent, en France, les principes de l'association : depressifs anonymes. 2) de permettre a ses membres de sortir de la depression et d'aider d'autres depressifs a en sortir",
        "objet_social1": {
          "code": "019040",
          "libelle": "Aide aux personnes en danger, solitude, désespoir, soutien psychologique"
        },
        "domaines_interet_general": [
          "Sportif"
        ],
        "activite_internationale_prevue_par_statuts": false
      },
      "periodes_utilite_publique": [
        {
          "date_reconnaissance": "2018-04-10",
          "date_fin": null
        }
      ],
      "periodes_grande_capacite_juridique": [],
      "filiation": [],
      "union": {
        "type": "Fédération",
        "date_entree": "2015-01-01",
        "associations_membres": [
          "W442001748",
          "W442001749"
        ]
      },
      "dirigeants": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration"
        }
      ],
      "beneficiaires_effectifs": [
        {
          "nom": "DUPONT",
          "prenom": "Marie",
          "fonction": "Président",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1975-04-12",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Juriste",
          "date_entree_fonction": "2018-06-23",
          "date_sortie_fonction": null,
          "fondateur": false,
          "adresse_domiciliation": {
            "adresse_complete": "20 Rue Exemple 75001 Paris",
            "pays": "France"
          }
        },
        {
          "nom": "MARTIN",
          "prenom": "Paul",
          "fonction": "Trésorier",
          "qualite": "Membre du conseil d'administration",
          "date_naissance": "1960-01-30",
          "nationalite": "France",
          "pays_residence": "France",
          "profession": "Comptable",
          "date_entree_fonction": "2010-03-01",
          "date_sortie_fonction": "2021-12-31",
          "fondateur": true,
          "adresse_domiciliation": {
            "adresse_complete": "3 Chemin Exemple 44000 Nantes",
            "pays": "France"
          }
        }
      ],
      "personnes_morales_liees": {
        "fondees": [
          {
            "type": "Association",
            "identifiant": "W442001750",
            "nom": "ASSOCIATION EXEMPLE JEUNES"
          }
        ],
        "siegeant": [
          {
            "type": "Entreprise",
            "identifiant": "98765432100012",
            "nom": "ENTREPRISE EXEMPLE",
            "adresse_complete": "1 Place Exemple 69001 Lyon"
          }
        ]
      },
      "etablissements": [
        {
          "nom": "Antenne de Saint-Nazaire",
          "date_ouverture": "2012-09-01",
          "adresse_complete": "5 Rue Exemple 44600 Saint-Nazaire",
          "siret": null
        }
      ],
      "situation_financiere": {
        "annees_subventions_publiques": [
          2023,
          2024
        ],
        "annees_liberalites": [
          2024
        ],
        "periodes_autorisation_appel_generosite_publique": [
          {
            "date_debut": "2023-01-01",
            "date_fin": "2023-12-31"
          }
        ],
        "comptes_annuels": [
          {
            "annee": 2024,
            "total_actif_immobilise": 120000,
            "fonds_propres": 80000,
            "total_bilan": 250000,
            "concours_publics_subventions_exploitation": 40000,
            "subventions_publiques": 35000,
            "total_produits": 310000,
            "total_charges": 300000,
            "resultat": 10000,
            "observation_commissaire_aux_comptes": false,
            "nature_information_commissaire_aux_comptes": null,
            "detention_parts_societes": false
          }
        ],
        "annees_appel_generosite_publique": [
          2023
        ],
        "appels_generosite_publique": [
          {
            "annee": 2023,
            "montant_ressources": 50000,
            "montant_ressources_appel": 45000,
            "causes": [
              "Sportif"
            ],
            "modalites": [
              "Internet"
            ],
            "objectifs": "Financer les équipements des clubs",
            "motif_declaration": null,
            "collecte_pour_autres_organismes": false
          }
        ],
        "annees_financements_etrangers": [],
        "financements_etrangers": [],
        "activites_internationales": []
      },
      "patrimoine": {
        "liberalites": [
          {
            "annee": 2024,
            "type": "Legs",
            "valeur": 25000
          }
        ],
        "biens_immobiliers": [
          {
            "description": "Local associatif",
            "adresse_complete": "19 Avenue du Clos du Cens 44300 Nantes",
            "valeur": 300000,
            "type_acquisition": "Onéreux",
            "finalite": "Administration"
          }
        ]
      },
      "conformite_comptable": {
        "en_regle": true,
        "exercices_transmis": [
          2023,
          2024
        ]
      },
      "documents": [
        {
          "id": "statuts-1",
          "type": "Statuts",
          "nom_original": "Statuts 2018.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "comptes-2024",
          "type": "Comptes",
          "nom_original": "Comptes 2024.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        },
        {
          "id": "pv-ag-2024",
          "type": "Procès verbal",
          "nom_original": "PV AG 2024.pdf",
          "type_mime": "application/pdf",
          "taille": 120000,
          "date_effet": "2024-03-12",
          "date_depot": "2024-03-20",
          "url": "https://raw.githubusercontent.com/datagouv/apistration/refs/heads/develop/mocks/payloads/api_entreprise_v3_mi_siaf_fondations/exemple-piece-jointe-fondation.pdf"
        }
      ]
    },
    "links": {},
    "meta": {
      "date_derniere_mise_a_jour": "2026-04-27"
    }
  }
  ```

  </p>
  </details>

  <details><summary>Commande cURL</summary>
  <p>

  ```bash
  curl -H "Authorization: Bearer $token" \
    -G -d 'recipient=10000001700010' -d 'context=Contexte+de+la+requ%C3%AAte' -d 'object=Objet+de+la+requ%C3%AAte' \
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/associations/W224002133"
  ```

  </p>
  </details>
* [404.yaml](404.yaml)

  Status `404`

  Association non trouvée

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "siren_or_siret_or_rna": "W432543654"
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
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/associations/W432543654"
  ```

  </p>
  </details>
