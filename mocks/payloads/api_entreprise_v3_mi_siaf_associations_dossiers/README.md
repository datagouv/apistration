# Journal des démarches d'une association
* [200.yaml](200.yaml)

  Status `200`

  Association ayant déposé une création puis une modification

  <details><summary>Paramètres</summary>
  <p>

  ```json
  {
    "rna": "W442001747"
  }
  ```

  </p>
  </details>

  <details><summary>Réponse API</summary>
  <p>

  ```json
  {
    "data": {
      "rna": "W442001747",
      "dossiers": [
        {
          "type": "Création",
          "demarche": "Création d'une association loi 1901 (numérique)",
          "statut": "accepté",
          "date_depot": "2023-01-19",
          "date_decision": "2023-01-30",
          "publication_joafe": {
            "date": "2023-02-07",
            "numero_parution": "20230006",
            "numero_annonce": "2"
          },
          "type_dissolution": null,
          "date_decision_administrative": null,
          "date_decision_repressive": null
        },
        {
          "type": "Modification",
          "demarche": "Modification d'une association loi 1901 (numérique)",
          "statut": "en instruction",
          "date_depot": "2025-07-15",
          "date_decision": null,
          "publication_joafe": {
            "date": null,
            "numero_parution": null,
            "numero_annonce": null
          },
          "type_dissolution": null,
          "date_decision_administrative": null,
          "date_decision_repressive": null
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
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/associations/W442001747/dossiers"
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
    "rna": "W432543654"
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
    --url "https://staging.entreprise.api.gouv.fr/v3/ministere_interieur/siaf/associations/W432543654/dossiers"
  ```

  </p>
  </details>
