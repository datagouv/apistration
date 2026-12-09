# Règles de conception des endpoints

Règles strictes, à connaître avant de concevoir ou de modifier un
endpoint. Y déroger demande une raison écrite (ici, dans la liste des
exceptions de la règle concernée).

## 1. API Particulier : toute clé racine de la réponse est derrière un scope

Dans un serializer API Particulier v3 et plus, chaque attribut racine
porte un `if: -> { scope?(:...) }`, et le scope est déclaré dans
[`commons/data/authorizations.yml`](../../../commons/data/authorizations.yml).
Une nouvelle clé reçoit son propre scope ; seules des clés indissociables
partagent un scope.

**Pourquoi** : un scope est une donnée que l'habilitation (Datapass)
accorde ou non. Une clé sans scope est servie à tout porteur d'un jeton
de l'endpoint, quelle que soit la donnée qu'il a été autorisé à recevoir.
La vérification du contrôleur ne suffit pas : elle n'exige qu'un des
scopes de l'endpoint.

**Précédents** :

- `app/serializers/api_particulier/cnav/participation_familiale_eaje/v3.rb` :
  `allocataires`, `enfants`, `adresse`,
  `parametres_calcul_participation_familiale`, un scope chacun ;
- clés indissociables sous un même scope : `est_beneficiaire` et
  `date_debut_droit` (AAH, ASF, CSS, RSA, prime d'activité),
  `annee_scolaire`, `est_scolarise` et `statut_eleve` (MEN scolarités).

**Exceptions** : `identifiant` de France Travail indemnités v3, qui est
le paramètre d'entrée renvoyé tel quel, pas une donnée du fournisseur.

**Contrôle** : `spec/serializers/api_particulier/v3_and_more/base_serializer_subclasses_spec.rb`
rend chaque serializer v3 et plus sans aucun scope et échoue si une clé
racine apparaît. Une exception se déclare dans
`root_keys_served_without_scope` et se justifie dans la liste ci-dessus.

## 2. Nouvelle clé derrière un nouveau scope = nouvelle version

Par défaut, ajouter une clé derrière un nouveau scope, c'est créer une
nouvelle version de l'endpoint, dont le serializer hérite de la
précédente.

**Pourquoi** : la réponse d'une version est un contrat. Les clients qui
reçoivent le nouveau scope sans avoir migré ne doivent pas voir changer
la réponse de la version qu'ils appellent.

**Précédents** :

- CNOUS étudiant boursier v5 = v4 + `ine` derrière `cnous_ine`
  (`58d3c246e`, `app/serializers/api_particulier/cnous/etudiant_boursier/v5.rb`) ;
- MEN scolarités v5 = v4 + `regime_pensionnat` derrière
  `men_regime_pensionnat` (`414c7ee47`,
  `app/serializers/api_particulier/men/scolarites_serializer/v5.rb`).

Quand les habilitations existantes doivent recevoir le nouveau scope sans
démarche de leur part, une migration côté `site/` le leur ajoute :
précédent
[`site/db/migrate/20250326104012_migrate_tokens_scopes_to_api_particulier_v3.rb`](../../../site/db/migrate/20250326104012_migrate_tokens_scopes_to_api_particulier_v3.rb).

**Exception** : un arbitrage produit explicite peut enrichir la version
existante sans en créer une, quand trois conditions tiennent :

- l'ajout a été annoncé aux consommateurs ;
- c'est une donnée attendue par tous ;
- le choix est fait explicitement par le produit, pas par défaut.

Le nouveau scope est alors ajouté à tous les jetons existants par une
migration côté `site/`. Cas réel, API-7115 : `dossier_allocataire`
derrière `cnav_participation_familiale_eaje_dossier_allocataire`,
ajouté à la v3 de la participation familiale EAJE sans v4. Les éditeurs
attendaient la donnée depuis des mois, jamais une montée de version, et
une migration avant janvier n'était pas souhaitable.

Dans les deux cas, le scope est d'abord ajouté aux habilitations côté
DataPass, en production, avant que la migration `site/` ne tourne. Sinon
la prochaine revalidation DataPass retire le scope : le webhook remplace
les scopes du jeton par ceux de l'habilitation DataPass
(`site/app/interactors/datapass_webhook/create_or_prolong_token_model.rb`).

**Exception sans jeton existant** : quand aucune habilitation de
production ne porte encore le scope socle de l'endpoint, la version
peut s'enrichir sans migration, puisqu'aucun consommateur ne voit sa
réponse changer. Les nouveaux scopes sont accordés par DataPass aux
habilitations à venir. Cas réel, pièces jointes des fondations :
`documents`, filtré par type de pièce entre le scope socle
`fondations_mi_siaf`, le nouveau `fondations_mi_siaf_comptes` et
`fondations_mi_siaf_controle`, ajouté à la v3 de
`/v3/ministere_interieur/siaf/fondations` sans v4. La v3 venait d'être
mise en production sans les pièces servies en environnement de test,
retrait annoncé sur la fiche comme provisoire, et aucune habilitation de
production ne portait `fondations_mi_siaf` ; le produit a choisi de
rendre les pièces dans la même version.

Toute nouvelle version s'accompagne d'une itération sur les SDKs
(`clients/`, cf. `CLAUDE.md` racine).

## 3. Un endpoint = un seul fournisseur de données

Un endpoint appelle un seul fournisseur de données (FD). On évite au
maximum d'en appeler un deuxième.

**Pourquoi** : chaque FD de plus est une raison de plus de tomber en
panne, et l'endpoint n'est disponible que si tous ses FD le sont.

**Exceptions** :

- **Dictionnaires DGFIP (Adélie)**, pour les bilans Banque de France
  (`app/interactors/banque_de_france/bilans_entreprise/enrich_resource_collection_with_dictionaries.rb`).
  Les liasses fiscales les appellent aussi, mais c'est le même FD
  (`app/interactors/dgfip/liasses_fiscales/retrieve_dictionaries_with_fallback.rb`,
  `app/organizers/dgfip/dictionaries.rb`). Mis en cache et stockés en
  local avec repli
  (`app/interactors/dgfip/liasses_fiscales/retrieve_dictionary_from_cache_or_remote.rb`) :
  le risque de panne est faible.
- **Transcogage INSEE (Métadonnées)**, pour les endpoints avec civilité
  qui acceptent le nom de la commune de naissance à la place de son code
  COG : MESRI statut étudiant, CNOUS étudiant boursier
  (`app/interactors/civility/extract_code_commune_from_transcogage.rb`).
  Appelé seulement quand le client ne fournit pas le code, sans copie
  locale : une panne INSEE fait tomber ces appels-là.

Un appel imbriqué vers un autre FD se déclare avec `delegates_to`, ce qui
permet de le retrouver (`grep -rn delegates_to app`).

## 4. Un attribut de type `object` n'est jamais `nullable`

Dans le schéma de la réponse d'un endpoint de données fournisseur (fiches
`commons/endpoints/`, swagger généré dans `commons/swagger/`), un
attribut `type: object` ne porte jamais
`nullable: true`. La réponse renvoie toujours toutes les clés et
sous-clés de l'objet : quand la donnée manque, les feuilles sont à `null`
(ou `[]` pour un tableau), jamais l'objet entier à `null`.

**Pourquoi** : le client lit `objet.cle` sans tester l'objet avant. Un
objet à `null` casse ce code sur le seul cas où la donnée manque, souvent
absent de ses tests. Une forme stable garde aussi les SDKs (`clients/`)
simples : un seul type par attribut.

**Précédents** :

- `app/interactors/qualifelec/certificats/build_resource_collection.rb` :
  `classification` vaut `{ code: nil, label: nil }` sans classification ;
- `app/interactors/dgfip/liens_capitalistiques/build_resource_from_liasses_fiscales.rb`
  (`build_date_naissance`) et
  `app/serializers/api_entreprise/dgfip/liens_capitalistiques_serializer/v3.rb`
  (`empty_personne_morale`) : objets aux feuilles `nil` ;
- `app/interactors/urssaf/attestations_sociales/build_resource.rb`
  (`empty_document_attributes`) : le document absent garde toutes ses
  clés.

**Hors champ** : les endpoints d'outillage, qui ne servent pas de donnée
fournisseur (introspection du jeton, catalogue d'erreurs) ; leur `null`
garde son sens propre, par exemple `delegation` de l'introspection.

**Limite** : la règle ne couvre pas les clés retirées par le filtrage des
scopes, qui disparaissent de la réponse au lieu de valoir `null`
(règle 1 côté API Particulier, mais aussi
`app/serializers/api_entreprise/mi/siaf/fondations_serializer/v3.rb`
côté API Entreprise).

**Exceptions** : justifiées au cas par cas, il n'y a pas de critère
général. Les contrats publiés avant la règle se corrigent en place, sans
nouvelle version, avec les SDKs ; chacun sort de la liste avec sa PR.

- MEN scolarités v5, `regime_pensionnat`
  (`commons/endpoints/_swagger_shared/men.yml`, clé
  `men.scolarite.v5_attributes.regime_pensionnat`) : `null` sans code
  régime (`app/interactors/men/scolarites/build_resource.rb:50`) ;
- SIAF fondations, `identite.cloture_exercice`
  (`commons/endpoints/_swagger_shared/siaf.yml`, clé
  `siaf.fondations.attributes.identite.properties.cloture_exercice`) :
  `null` sans date de clôture
  (`app/interactors/mi/siaf/fondations/build_resource.rb:103`) ;
- DataSubvention, `demande_subvention`
  (`commons/endpoints/api_entreprise/datasubvention_subventions.yml`) :
  `null` pour un versement sans demande connue
  (`app/interactors/data_subvention/subventions/build_resource_collection.rb:15`).
  Exception permanente : Data.subvention reçoit des versements Chorus
  dont il ne connaît aucune demande (Dreal, opérateurs) ; `null` y dit
  qu'aucune demande n'existe, une demande aux feuilles `null` ferait
  croire à un dossier vide.

Deux autres cas restent déclarés `nullable` le temps de les corriger :

- déclarés à tort, jamais `null` (correction de la fiche seule) :
  SIAF fondations `identite.service_instructeur` (le builder renvoie
  toujours un hash) et Qualibat `entity.certifications[]` (un code hors
  nomenclature donne `{ code:, nom: nil }`) ;
- SIAF associations et associations open data, en mode prochainement :
  `identite.service_instructeur`, `identite.cloture_exercice` et
  `groupement` sur les deux, `dirigeants[].personne_morale` sur
  associations seul, à mettre en conformité avant la sortie du mode
  prochainement.

**Écarts connus** : code de production qui enfreint la règle sans la
déclarer, à ne pas prendre pour précédent. Le corriger change le contrat
public : sujet à part, avec les SDKs.

- objet à `null` déclaré non `nullable` : SDH statut sportif v3,
  `informations_statut` (`app/interactors/sdh/statut_sportif/build_resource.rb:41`) ;
  INPI extrait RNE, `identite_entreprise.adresse_siege_social` et
  `etablissements[].adresse` sans adresse
  (`app/interactors/inpi/rne/extrait_rne/concerns/data_formatters.rb:51`),
  et `etablissements[]` qui contient `null` quand l'établissement
  principal est fermé
  (`app/interactors/inpi/rne/extrait_rne/concerns/etablissement_extractor.rb:17`) ;
- clés omises hors scopes : DataSubvention `paiements[].programme` et
  `demande_subvention.description_des_projets.estimation_cout_total`
  (`app/interactors/data_subvention/subventions/build_resource_collection.rb:53`
  et `:110`) ; INPI actes et bilans, `type_acte` et `type_decision`
  retirés par `.compact`
  (`app/interactors/inpi/rne/actes_bilans/build_resource.rb:42`) ;
  INPI extrait RNE, `identite_entreprise` vide sans personne
  (`app/interactors/inpi/rne/extrait_rne/concerns/entreprise_extractor.rb:7`).

**Contrôle** : `spec/acceptances/open_api_nullable_objects_spec.rb`
parcourt les swaggers générés (`commons/swagger/openapi-entreprise.yaml`
et `openapi-particulier.yaml`) en entier, composants et
`additionalProperties` compris, et échoue sur tout `object` `nullable`
hors `declared_exceptions`, qui se justifient dans la liste ci-dessus,
et hors `tooling_paths`, les endpoints d'outillage.
Elle échoue aussi sur une exception qui n'existe plus. Elle ne voit que
les déclarations : un objet renvoyé à `null` sans être déclaré
`nullable` ne se voit qu'en lisant le serializer ou le `build_resource`.
