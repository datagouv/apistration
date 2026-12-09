# Règles de conception des endpoints

Règles strictes, à connaître avant de concevoir ou de modifier un
endpoint. Y déroger demande une raison écrite (ici, dans la liste des
exceptions de la règle concernée).

## 1. API Particulier : scopes et clés racines de la réponse vont ensemble

Dans un serializer API Particulier v3 et plus, chaque attribut racine
porte un `if: -> { scope?(:...) }`, et le scope est déclaré dans
[`commons/data/authorizations.yml`](../../../commons/data/authorizations.yml).
Une nouvelle clé reçoit son propre scope ; seules des clés indissociables
partagent un scope.

Réciproquement, un scope porte toujours sur des clés racines : il ne
filtre jamais une sous-clé d'un objet, ni un champ des éléments d'une
liste. Aucun `scope?` dans un bloc d'attribut, une méthode privée ou un
serializer imbriqué, et tout scope d'un endpoint v3 et plus dans
`authorizations.yml` correspond à au moins une clé racine. Une donnée qui
mérite son propre scope devient une clé racine.

**Pourquoi** : un scope est une donnée que l'habilitation (Datapass)
accorde ou non. Une clé sans scope est servie à tout porteur d'un jeton
de l'endpoint, quelle que soit la donnée qu'il a été autorisé à recevoir.
La vérification du contrôleur ne suffit pas : elle n'exige qu'un des
scopes de l'endpoint. Dans l'autre sens, s'arrêter aux clés racines
garde une forme de réponse stable : une clé reçue a toujours toutes ses
sous-clés, la documentation (swagger, fiche) décrit une seule forme par
clé et un client n'a pas à deviner quels champs ses scopes lui ont
retirés.

**Précédents** :

- `app/serializers/api_particulier/cnav/participation_familiale_eaje/v3.rb` :
  `allocataires`, `enfants`, `adresse`,
  `parametres_calcul_participation_familiale`, un scope chacun ;
- clés indissociables sous un même scope : `est_beneficiaire` et
  `date_debut_droit` (AAH, ASF, CSS, RSA, prime d'activité),
  `annee_scolaire`, `est_scolarise` et `statut_eleve` (MEN scolarités).

**Exceptions** :

- `identifiant` de France Travail indemnités v3, qui est le paramètre
  d'entrée renvoyé tel quel, pas une donnée du fournisseur ;
- sous-clés filtrées par scope, antérieures à la règle et conservées
  parce que les ramener aux clés racines change le contrat public (sujet
  d'une nouvelle version, règle 2) ; à ne pas reproduire :
  - `app/serializers/api_particulier/gip_mds/service_civique_serializer/v3.rb:14-18` :
    `organisme_accueil` (`gip_mds_service_civique_organisme_accueil`),
    `date_debut_contrat` et `date_fin_contrat`
    (`gip_mds_service_civique_dates`) dans `statut_actuel` et
    `statut_passe` ;
  - `app/serializers/api_particulier/mesri/statut_etudiant_serializer/v3.rb:10-13` :
    `est_inscrit`, `code_cog_insee_commune`, `regime_formation` et
    `etablissement_etudes` de chaque élément de `admissions`, un scope
    `mesri_admission_*` chacun ;
- `cnous_statut_bourse`, déclaré pour les trois endpoints CNOUS étudiant
  boursier v3 et plus sans aucune clé : reliquat de la v2 (`statut`,
  `statutLibelle`), où il garde son usage.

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
