---
name: edit-endpoint
description: >
  Modifier la documentation d'un endpoint API : fiche metier (perimetre, FAQ,
  keywords, description) ou swagger (schema OpenAPI, attributs, tags).
  Utiliser quand l'utilisateur veut editer, ajouter ou mettre a jour un endpoint
  dans le catalogue API Entreprise ou API Particulier. Triggers : "modifier la fiche",
  "ajouter un endpoint", "mettre a jour le swagger", "changer la description",
  "ajouter une FAQ", "modifier le perimetre", "editer endpoint".
---

# Editer un endpoint

## Localiser le fichier

Tout est dans `commons/endpoints/` :

```
commons/endpoints/
  api_entreprise/*.yml      # endpoints API Entreprise
  api_particulier/*.yml     # endpoints API Particulier
  _swagger_shared/          # swagger partage (ancres YAML entre endpoints)
```

Trouver un endpoint par uid :

```bash
grep -r "uid: 'provider/resource'" commons/endpoints/
```

## Format d'un fichier endpoint

```yaml
fiche:
  - uid: 'provider/resource'
    path: '/v3/provider/resource/{param}'
    controller: 'api_entreprise/v3_and_more/provider/resource'  # cf. section dediee
    position: 501                    # ordre dans le catalogue
    opening: protected               # protected ou public
    provider_uids: ['provider']
    call_id: "SIRET"
    keywords: [mot, cle]
    perimeter:
      entity_type_description: |+    # qui est concerne
      geographical_scope_description: |+
      updating_rules_description: |+
      know_more_description: |+
      entities: [entreprises, associations]
    data:
      description: |+                # description des donnees renvoyees
    parameters:
      - Description du parametre
    format:
      - Donnee structuree JSON
    faq:
      - q: "Question ?"
        a: |+ Reponse
    historique: |+                    # changelog entre versions
    swagger:
      provider.resource_name:        # cle dottee = SwaggerData.get path
        title: "Titre swagger"
        description: "Description technique"
        tags: ["Categorie"]
        attributes:                  # ou document_url_properties pour PDF
          champ:
            type: "string"
            title: "Titre"
            example: "valeur"
```

## Champ `controller`

Le `controller` doit pointer vers le controller Rails reel cote siade (sans
`#action`). Sert au dashboard fournisseur pour relier la fiche aux
`access_logs.controller`. Pour le retrouver :

```bash
cd siade && bundle exec rails routes | grep '<provider>'
```

Exemples :
- `api_entreprise/v3_and_more/insee/etablissements`        (entreprise v3+)
- `api_particulier/v3_and_more/cnav/quotient_familial`     (particulier v3+)
- `api_particulier/v2/cnav/quotient_familial`              (particulier v2 legacy)

## Definitions de champs

Une definition de champ ou une valeur d'enum, dans la fiche comme dans le
swagger, vient d'un document du fournisseur (swagger, contrat d'interface,
documentation). Quand le fournisseur n'en donne pas, poser la question au
PO et attendre sa reponse avant d'ecrire la definition : une definition
ecrite par nous devient un contrat envers nos utilisateurs.

## Regles de redaction

Regles de la relecture metier (API-7837), pour la carte du catalogue,
la fiche et le swagger :

- **Carte du catalogue** : la `description` de l'operation dans le swagger
  est le texte de la carte. 200 caracteres au plus. Elle dit ce que sont
  les donnees et d'ou elles viennent, sans detailler la liste des donnees :
  ce detail va dans `data.description` de la fiche.
- **Casse** : les noms longs s'ecrivent en minuscules, suivis du sigle
  entre parentheses : « repertoire national des associations (RNA) »,
  « le ministere de l'Interieur » (seul le domaine du ministere prend une
  majuscule).
- **Vocabulaire** : jamais « scopes du jeton » ni « scopes de votre
  jeton », qui ne parlent pas a l'utilisateur : dire « droits de
  l'habilitation ».

La longueur de la carte, la casse et le vocabulaire sont verifies par
`site/spec/endpoint_documentation_wording_spec.rb`. Pas d'exception : une
carte trop longue se raccourcit. L'absence de liste de donnees dans la
carte n'est verifiee que par la relecture.

## Fiche metier

Modifier les champs sous `fiche:` (hors `swagger:`). Valider :

```bash
cd site && bundle exec rspec spec/stores/
```

## Swagger

### Swagger embarque

Modifier `fiche[].swagger:` dans le fichier endpoint. La cle dottee (`provider.resource_name`) correspond a `SwaggerData.get('provider.resource_name.property')` dans les specs rswag.

### Swagger dans `_swagger_shared/`

Les providers multi-endpoints gardent leur swagger dans `_swagger_shared/<provider>.yml` :
insee, cnav, dgfip, inpi_rne, mi, infogreffe, cnous, mesri, men, france_travail, gip_mds.

Definitions partagees : `_swagger_shared/00_commons.yml` (params SIREN/SIRET), `_swagger_shared/civility.yml` (identite pivot).

### Valider le swagger

```bash
cd siade && bundle exec rspec spec/requests/api_entreprise/v3_and_more/<provider>/<resource>/
bin/generate_swagger.sh
```

## Ajouter un endpoint

1. Copier le template : `commons/endpoints/template.entreprise.yml.example` (ou `particulier`)
2. Creer le fichier dans `commons/endpoints/api_entreprise/` ou `api_particulier/`
3. Remplir fiche + swagger
4. Creer la spec rswag dans `siade/spec/requests/`
5. `cd siade && bin/generate_swagger.sh`
6. Si `parameters:` contient `FranceConnect` (endpoint API Particulier),
   mettre a jour la liste des API FranceConnectees (section dediee ci-dessous)

## Modalite d'appel FranceConnect (API Particulier)

Des qu'un endpoint API Particulier gagne ou perd `FranceConnect` dans son
champ `parameters:` (nouvel endpoint ou modification d'un endpoint existant),
mettre a jour le tableau "Liste des API FranceConnectees" dans
`site/config/locales/api_particulier/fiches_pratiques_entries.fr.yml`
(fiche `modalite_appel_france_connect`, ancre `liste-api-particulier-franceconnectees`).

Ce tableau est **statique** (markdown ecrit a la main) : rien ne le
regenere depuis les fiches, donc rien ne le garde synchronise
automatiquement — une modification de `parameters:` sans mise a jour de ce
tableau le rend perime silencieusement.

- Champ de reference : `parameters:`, pas `call_id:` — `call_id` est un
  champ legacy qui peut contenir des valeurs obsoletes (ex. `education_nationale/statut_eleve_scolarise`
  liste encore `FranceConnect` dans `call_id` alors que ce n'est plus une
  modalite disponible ; seul `parameters:` pilote le badge FranceConnect
  affiche ailleurs sur le site, cf. `site/app/views/api_particulier/endpoints/_endpoint.html.erb`
  et `_details.html.erb`).
- Nom du fournisseur affiche dans la colonne : reprendre exactement le
  `name:` du provider dans `site/config/locales/api_particulier/providers.fr.yml`
  (acronymes en majuscules : `CNAF & MSA`, `MESRI`, `CNOUS`, pas `Cnaf & msa`/`Mesri`/`Cnous`).
- Lien `[Fiche metier]` : `<%= endpoint_path(uid: '...') %>` avec le uid
  exact de l'endpoint — un uid errone casse le rendu de la page.
- Valider apres modification :
  ```bash
  cd site && bundle exec rspec spec/features/api_particulier/cas_usages_spec.rb
  ```
