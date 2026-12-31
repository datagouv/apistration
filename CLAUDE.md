# CLAUDE.md - Apistration Monorepo Guide

Ce dépôt regroupe plusieurs projets ; chacun a son propre `CLAUDE.md`
avec les conventions spécifiques :

- `siade/CLAUDE.md` — backend SIADE (API Entreprise / API Particulier)
- `site/CLAUDE.md` — admin SIADE (front + back-office)
- `mocks/CLAUDE.md` — mocks fournisseurs
- `clients/` — SDKs officiels (`clients/SPECS.md` normatif, `clients/ruby/`
  et `clients/node/` ; autres langages à venir)

## Conventions transverses

- Messages de commit rédigés en anglais.
- Un commit = une intention. Un nettoyage que la feature n'exige pas (boy
  scout, nouveau hook dans une classe de base, renommage) va dans son propre
  commit, avant celui qui l'utilise : mélangé à la feature, il se lit comme
  un changement requis.
- Specs Rails : tester le comportement propre (scopes, méthodes,
  validations) et la validité des factories, jamais les associations
  ActiveRecord (`belongs_to`, `has_many`…) : ce serait tester le framework.
- **Toute itération sur une signature d'API publique** (nouveau endpoint,
  nouvelle version, paramètre ajouté/supprimé/renommé/rendu optionnel,
  changement de format de réponse, dépréciation) doit s'accompagner d'une
  itération sur les clients officiels dans `clients/` — au minimum
  régénération du scaffolding pour **les deux SDKs** :
  - Ruby : `clients/ruby/bin/scaffold_resources`
  - Node : `cd clients/node && npx tsx bin/scaffold-resources.ts`

  puis release SemVer-correcte (cf. skill `release-new-version`). Un
  changement serveur sans mise à jour client = SDK qui ment à ses utilisateurs.
  Exception pour un endpoint encore en mode prochainement, la release
  n'étant « pas pour un prochainement » : le scaffolding des deux SDKs est
  régénéré comme ci-dessus, mais l'endpoint n'appelle pas à lui seul une
  release ; sa release vient quand il sort du mode prochainement.
- **Un endpoint ne sort pas en production sans ping** : entrée dans
  `commons/pings.yml` avec un identifiant réel, validé en production et
  léger, `ping_url` dans sa fiche et test case dans
  `siade/config/endpoints_with_test_case.yml`. Détails et specs qui le
  vérifient : `siade/docs/development/integration_nouvelle_api.md`
  § Sortie en production.

## Règles de review

`REVIEW.md` liste les PR à faible risque mergeables sans relecture
détaillée, sur la caution de leur auteur. **Avant d'annoncer une PR
prête** (à l'utilisateur, dans un rapport, sur le ticket) : une fois la
PR relue, corrigée et la CI verte, la confronter à chaque règle de
`REVIEW.md`. Si toutes les conditions d'une règle tiennent, lancer
`bin/vouch-auto-mergeable <règle> "<preuve>"`, qui pose le statut et le
label ; sinon, dire dans l'annonce qu'aucune règle ne s'applique, avec la
condition qui manque à la règle la plus proche. Le merge d'une PR
vouchée suit `REVIEW.md` § Merging.

Avant de redemander une review, chaque fil ouvert par un humain a une
réponse dans le fil, qui nomme le commit qui le traite quand il y en a
un : sinon le relecteur relit la PR pour retrouver son point encore
ouvert.

## Worktrees

Par défaut, tout développement démarre dans un worktree dédié sous
`worktrees/<nom>`, un worktree par sujet. Le nom est soit un ticket Linear
(`API-7345`), soit un slug pour une demande ad hoc sans ticket (`cnav-nir`).
Depuis n'importe quel worktree :

```bash
bin/setup_worktree.sh API-7345            # ticket Linear, branche déduite
bin/setup_worktree.sh cnav-nir            # demande ad hoc, branche feature/cnav-nir
bin/setup_worktree.sh API-7345 fix/insee  # branche imposée
bin/setup_worktree.sh -p 4000 API-7345    # ports imposés (siade 4000, site 4001)
cd worktrees/api-7345
```

Le script réutilise une branche existante (locale ou `origin/`) dont le nom
contient le nom donné — typiquement la branche générée par Linear
(`feature/api-7345-...`) — sinon crée `feature/<nom>` depuis `develop`.
Il génère ensuite dans `siade/` et `site/` un `.env.local` (dev) et un
`.env.test.local` (test, car dotenv ignore `.env.local` en `test`) avec :

- des bases Postgres propres au worktree (`siade_development_api_7345`,
  `admin_apientreprise_test_api_7345`, etc.) ;
- un `PORT` propre au worktree : `1NNNN` pour `siade`, `2NNNN` pour `site`,
  NNNN étant le numéro du ticket (API-7345 → 17345 / 27345) ou un hash du
  slug pour une demande ad hoc. Lu par `config/puma.rb`,
  `ProConnectConfig.host` et les URLs des mails.

puis lance `bundle install` et `bin/rails db:prepare` dans les deux apps,
une fois par environnement : la base de test est préparée avec
`RAILS_ENV=test` pour que les vues nommées d'après `Rails.env` (vue scenic
`consumption_summary` de `site/`) portent le bon nom.
`bin/rails s` suffit ensuite, sans `-p`. Plusieurs worktrees peuvent tourner
en parallèle.

Ne pas démarrer un développement sur le worktree principal sauf demande
explicite.

### Nettoyage après merge

Dès qu'une PR liée à un worktree est mergée, nettoyer dans la foulée, sans
attendre qu'on le redemande, depuis le worktree principal :

```bash
bin/remove_worktree.sh API-7345
bin/remove_worktree.sh cnav-nir
```

Le script arrête les serveurs du worktree, supprime le worktree, la branche
locale (la branche distante est conservée) et toutes ses bases Postgres.

## Ressources partagées (`commons/`)

- `commons/endpoints/` — fiches descriptives des endpoints (YAML). Contient
  la documentation utilisateur (périmètre, paramètres, FAQ, historique des
  versions) affichée sur le site. C'est ici qu'il faut modifier la doc
  d'un endpoint.
- `commons/swagger/` — fichiers OpenAPI générés (ne pas éditer à la main,
  régénérer via `siade/bin/generate_swagger.sh`).
- `commons/data/authorizations.yml` — scopes d'accès API.
- `commons/security_events.yml` — catalogue des security events envoyés
  au CISRT (SOC DINUM) dans les logs logstash, sous la clé
  `security_events`. Un event non déclaré ne peut pas être émis
  (`SecurityEvent.emit`). C'est un contrat avec le CISRT : toute PR qui
  modifie ce fichier doit être signalée au CISRT, qui écrit ses règles
  de détection à partir de lui.
- `commons/security_events_log_format.md` — format des lignes logstash
  qui portent ces events (une ligne par requête et par event, champs,
  `user`, `outcome`), même contrat avec le CISRT et, côté siade, avec le
  filtre fluentd vers `access_logs`.

## Tests en CI

Le job `Tests` de chaque app est une matrice : `parallel_tests` répartit les
fichiers de specs entre tous les processus de la matrice (4 par job), d'après
les durées enregistrées dans `<app>/spec/durations.txt`. Le job `Coverage`
fusionne ensuite la couverture de tous les processus et vérifie le seuil.

- Un fichier de specs absent de `durations.txt` compte pour la durée moyenne :
  rien à faire à chaque nouveau spec. Quand un job dure nettement plus que les
  autres, réenregistrer les durées du dernier run de `develop` :
  `bin/record_spec_durations site` (ou `siade`), puis committer le fichier.
- Un fichier n'est jamais réparti entre deux processus : la durée du plus long
  est le plancher de la suite. Le scinder au-delà d'une trentaine de secondes.
- Changer le nombre de jobs : `groups`, `-n` et le nombre de processus passé à
  `bin/merge_coverage` vont ensemble. Ce dernier échoue si la couverture d'un
  processus manque.
- La CI de chaque app doit rester sous 3 minutes, attente de runner déduite.
  Chaque matin en semaine, le job `ci-durations-audit` de `.ags.yml` lance un
  audit quand la médiane des derniers runs de `develop` dépasse ce seuil. Une
  seule personne de l'équipe approuve ce job : chaque machine où il est
  approuvé lancerait son propre audit.
  Mesurer à la main : `bin/ci/durations-precheck`, avec `--branch <branche>`
  pour une branche (mesures sans verdict sous 5 runs réussis aux mêmes jobs).

## Duplication et complexité (exhale)

La CI de `siade/` et `site/` lance [exhale](https://github.com/tools4imps/exhale-ruby)
contre la merge base avec `develop`, depuis l'app :

```bash
bin/exhale dry --introduced-only --base origin/develop
bin/exhale complexity --base origin/develop
```

- Un finding `INTRODUCED` ou `SHIFTED` de `dry` : replier la copie dans
  l'original nommé par le `hint` (méthode, base class, concern, partial).
  Les findings `ALREADY THERE` ne bloquent pas (`--introduced-only`) mais
  se replient de préférence dans des PR à part.
- Un échec de `complexity` : découper la méthode qui dépasse le floor (8).
- Une copie qui doit rester se déclare dans le Contract de l'app
  (`siade/contract/`, `site/contract/`), sous un titre qui en donne la
  raison ; jamais via un flag ou un seuil. Une PR qui touche au Contract
  sort de toutes les règles de `REVIEW.md` : review normale.

Détails (règles de matching, pièges Herb) dans le `CLAUDE.md` de l'app.

## Outils partagés

### Sentry / Production Errors

Scripts à `bin/sentry/` (voir `bin/sentry/README.md`). Supportent les
projets `siade-backend` (défaut) et `siade-site` via `-P/--project` ou
`SENTRY_PROJECT`.

```bash
bin/sentry/issues                 # siade-backend
bin/sentry/issues -P siade-site   # siade-site
```

Les filtres spécifiques aux erreurs fournisseurs (`http_response_code`,
`http_response_body`, `provider`, controller/action) ne s'appliquent qu'à
`siade-backend`.

### Bump de Ruby

`bin/bump_ruby <version>` prépare l'arbre de travail (vérifications CI et
Docker, remplacement des références, installation, `bundle install`) sans
committer. Hors périmètre : la matrice de `.github/workflows/clients-ruby.yml`
(compatibilité des utilisateurs du SDK, sujet distinct). Un spec qui n'échoue
que sous la nouvelle version est souvent une course révélée par un changement
de vitesse : le comparer à froid (`rm -rf tmp/cache/bootsnap tmp/cache/assets`)
sous les deux versions (`RBENV_VERSION=...`) avant de soupçonner Ruby. Une PR de
bump Ruby ne relève d'aucune règle de `REVIEW.md` : review normale.
