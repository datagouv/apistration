# Admin API Entreprise Development Guide

## Build/Test/Lint Commands

### Testing
- Run all tests: `bundle exec rspec`
- Run single test file: `bundle exec rspec spec/path/to/file_spec.rb`
- Run specific test line: `bundle exec rspec spec/path/to/file_spec.rb:LINE_NUMBER`
- Run feature tests: `bundle exec rspec spec/features/`
- Run with guard (auto-test): `guard`

### Linting
- Run Rubocop: `bundle exec rubocop`
- Run Brakeman security scan: `./bin/brakeman` (fails on any warning, like CI)
- Ignore a false positive interactively: `./bin/brakeman_ignore`

### Development
- Start server: `./bin/local.sh`
- Run with Docker: `make start`

## Workflow

After each iteration:
1. Run `bundle exec rubocop` and fix any offenses
2. Run relevant tests with `bundle exec rspec spec/path/to/file_spec.rb`
3. Si l'itération est visible côté utilisateur (nouvel endpoint, nouvelle
   version de fiche, dépréciation, changement de paramètre ou de format
   de réponse, évolution du catalogue ou de la FAQ, etc.), ajouter une
   entrée dans `config/changelogs.yml` avec :
   - `date` (ISO `YYYY-MM-DD`)
   - `scope` : `api_entreprise`, `api_particulier` ou `both`
   - `title` court et factuel
   - `description` en markdown, **en liant les fiches mentionnées** via
     les Rails URL helpers (interpolés en ERB par `MarkdownInterpolator`),
     ex.
     `[étudiant boursier CNOUS](<%= endpoint_path(uid: 'cnous/statut_etudiant_boursier') %>)`,
     `[catalogue](<%= endpoints_path %>)`,
     `[FAQ](<%= faq_index_path %>)`. Pas de chemin en dur — si un helper
     change, tout suit.

   Pas d'entrée pour les commits internes (refacto, tests, bumps de
   dépendances, fix de pings fournisseur, etc.) ni pour un correctif qui
   ramène l'API à ce que sa documentation promettait déjà (même format de
   réponse, rien à changer côté appelant), même visible et même s'il
   précise la fiche ou la FAQ. Un correctif qui change ce que reçoit un
   appelant bien écrit (nouveau code d'erreur, nouveau refus, nouvelle
   contrainte sur un paramètre) a son entrée.

## Traçabilité des actions admin

Toute action d'écriture d'un admin dans le back-office (`Admin::`) DOIT être
tracée en base via un `AdminActivity` (inspiré du modèle `AdminEvent` de
DataPass). Le tracking n'est jamais fait dans le contrôleur : il passe par un
organizer qui se termine par l'interactor `Admin::TrackActivity`.

- Nouvelle action admin = organizer `Admin::...` dont le dernier interactor
  `organize`é est `Admin::TrackActivity`.
- L'organizer pose `context.admin_activity_name` et `context.admin_entity_key`
  (en `before`) ; pour un diff/payload riche, capturer
  `context.admin_before_attributes` / `context.admin_after_attributes` (ex.
  via un interactor `Capture...Attributes` placé juste avant `TrackActivity`).
- Le contrôleur appelle l'organizer en passant `admin: true_user` et
  `namespace:`.
- Garde-fou : `spec/organizers/application_organizer_spec.rb` échoue si un
  organizer `Admin::` ne se termine pas par `Admin::TrackActivity`.

## Security events (CISRT)

Les events envoyés au CISRT dans les logs logstash sont déclarés dans
`config/security_events.yml` (lien vers `commons/security_events.yml`).
Comme pour `Admin::TrackActivity`, ils sont émis par un organizer, jamais
depuis un contrôleur ni un modèle.

- L'organizer inclut `SecurityEvent::Tracking`, déclare
  `tracks_security_event '<domaine>.<objet>.<action>', target: :<clé du
  contexte>` et termine par `SecurityEvent::Track` (juste avant
  `Admin::TrackActivity` pour un organizer admin).
- Les interactors posent des données métier dans le contexte ; l'organizer
  choisit ce qui part dans les details (`details:`,
  `details_from_context:`, ou `computed_details:`, un lambda sur le
  contexte pour les valeurs dérivées, sans écrire dans un contexte
  partagé), uniquement des clés déclarées au catalogue.
- `tracks_security_event_failures` émet aussi en cas d'échec, avec
  `outcome: denied` et le message d'échec comme `reason`.
- `only_if:` prend un lambda sur le contexte : l'event n'est émis que si
  l'action a vraiment eu lieu (token créé plutôt que retrouvé, scopes
  réellement modifiés).
- Un flux qui porte plusieurs events (webhook DataPass, ban avec
  nouveau token) organise un organizer de tracking par event : chacun
  pose ses réglages pour sa seule exécution, l'imbrication est sûre.
- Quand une étape fait une action puis du travail qui peut échouer
  (sauvegarde suivante, mail, appel externe), ses organizers de tracking
  passent par `tracks_with` (`SecurityEvent::StepTracking`) : ils
  tournent même si l'étape échoue ou lève, pour qu'une action déjà
  écrite en base ne perde pas son event. Chacun n'émet que si son action
  a eu lieu (`only_if:`).
- La cible porte, à côté de son `id`, les identifiants lisibles de son
  type (`SecurityEvent::Target`, déclarés sous `target_types` au
  catalogue) : email d'un user, nom et SIRET d'un éditeur, DataPass ID
  d'une demande ou d'un token. `target_fields:` (lambda sur le contexte)
  complète une cible sans record, comme le webhook DataPass.
- L'acteur par défaut est l'utilisateur de la requête (posé dans
  `ApplicationController`) ; `actor:` prend un lambda sinon. Membre d'un
  éditeur, il porte aussi `editor_name` et `editor_siret`
  (`actor_fields` au catalogue).
- Format des lignes, contrat avec le CISRT :
  `commons/security_events_log_format.md`.
- Une requête qui émet des events écrit une ligne logstash de requête
  complète par event, répétée par `SecurityEventRequestLine` (prepend
  sur `process_action` de logstasher) : identiques sauf
  `security_event_index` (0 à N-1) et `security_events`, qui ne contient
  que cet event (le SIEM du CISRT ne lit que `security_events[0]`). Sans
  event, la requête garde sa ligne unique, sans ces champs. Chaque ligne
  de requête porte `user` (`SecurityEvent.request_actor`).
- Hors contrôleur (job), l'event a sa propre ligne (tag
  `security_event`) avec les champs d'une ligne de requête : ceux que
  pose `SecurityEventRequestContext` quand il y a une requête
  (`request_id`, `ip`, `method`, `path`, `user_agent_raw`), les autres
  à null, et `security_event_index` 0.
- Les events dont l'acteur est une personne (`user`, `editor`, `admin`)
  sont aussi stockés en base par `SecurityEvent::TelexSubscriber`
  (`TelexEntry`, 90 jours), pour le telex du tableau de bord admin, sauf
  connexions, fermetures de session et brouillons importés remplacés
  automatiquement. Un nouvel event y arrive sans code ; son libellé et
  ceux de ses details vont dans `config/locales/telex_entries.fr.yml`,
  à défaut le telex affiche leur nom. Hors requête (job, tâche rake),
  poser l'API avec `SecurityEvent.assign_namespace`, sinon l'entrée est
  visible des admins des deux API, comme toute action sur un éditeur ou
  un jeton éditeur, communs aux deux.
- Garde-fou : `spec/lib/security_event/catalog_spec.rb` échoue si un event
  tracké est absent du catalogue (et inversement), si un organizer ne
  termine pas par `SecurityEvent::Track`, ou si `SecurityEvent.emit` est
  appelé ailleurs que dans `SecurityEvent::Track`.

## Accessibilité (RGAA / DSFR)

- Lien ouvrant un nouvel onglet : toujours `external_link_to`
  (`ApplicationHelper`), jamais `target="_blank"` à la main. Il pose
  `rel="noopener noreferrer"` (reverse tabnabbing) et le libellé
  « (nouvelle fenêtre) » en `fr-sr-only` : ne pas ajouter ce libellé en
  plus. Accepte un texte ou un bloc, et des `html_options` (`class`, `id`,
  `title`).
- Markdown (`commons/endpoints`, FAQ, fiches pratiques) :
  `{:target="_blank"}` suffit, `NewTabSafeHtmlConverter` ajoute le `rel`
  et le libellé.
- Traduction contenant un lien HTML : écrire `rel="noopener noreferrer"`
  à côté de `target="_blank"`, sinon `spec/i18n_spec.rb` échoue, et
  `<span class='fr-sr-only'>(nouvelle fenêtre)</span>` dans le lien.
- Mails MJML : pas d'`external_link_to`, `fr-sr-only` n'existe pas dans
  leur CSS et le libellé y serait visible ; le markdown d'un mail passe
  par `without_screen_reader_labels` (`MailerUrlHelper`).
- Icône décorative : `aria-hidden="true"`.
- Plan du site (`shared/pages/sitemap.html.erb`, RGAA 12.1) : garde-fou
  `spec/features/sitemap_spec.rb`, qui échoue si une route GET sans
  paramètre d'un site n'y est pas liée et n'est pas dans ses exclusions.
- Specs feature : `expect(page).not_to expose_window_opener` vérifie
  qu'aucun lien de la page ne s'ouvre dans un nouvel onglet sans
  `rel="noopener"`.

## Responsive (téléphone et tablette)

Tout écran créé ou modifié, back-office `Admin::` compris, est utilisable
à 390 px (téléphone) et 768 px (tablette), sans régression à 1280 px. Le
vérifier dans l'app lancée, à ces trois largeurs, avant d'ouvrir la PR,
onglets, modales et sections chargées au défilement compris ; les
captures avant / après à 390 px vont dans la preuve de la PR.

- La page ne défile jamais horizontalement : un tableau large défile dans
  son conteneur, sans masquer de colonne.
- Tableau : pas de `fr-table--layout-fixed`, qui partage la largeur de
  l'écran à parts égales et coupe les mots toutes les deux lettres sur
  téléphone. Nouveau tableau : partial `shared/_dsfr_table`.
- Cellule au contenu long et insécable (email, jeton, intitulé) :
  `break-anywhere`, sinon elle pousse la colonne des actions hors de
  l'écran à 1280 px. Avec le partial, ajouter `fr-cell--multiline` : ses
  cellules sont en `nowrap`. Tester avec un email long sans tiret.
- Grille : `fr-col-12 fr-col-md-*`, jamais `fr-col-8` ou `fr-col-4` seuls ;
  groupe de boutons : `fr-btns-group--inline-md`.

## Code Style Guidelines

- **Testing**: RSpec, feature tests with Capybara.
- **Database**: Follow Rails conventions, use strong_migrations for safe changes.
  A data migration has no spec: its logic goes in a service the migration
  calls (as `ScopeBackfillService`), and the spec tests the service. A
  migration runs once, so its spec is dead weight after; the service and
  its spec serve the next migration.
- **Indent Style**: 2 spaces, consistent indentation for multiline
- **Comments**: DO NOT use comments

## Access URLs
- API Entreprise: http://entreprise.api.localtest.me:5000/
- API Particulier: http://particulier.api.localtest.me:5000/

Le port 5000 est celui du checkout principal ; dans un worktree, c'est le
`PORT` de `.env.local` (`2NNNN`, cf. `CLAUDE.md` racine § Worktrees).

## Local Login (development and staging only)
Bypass ProConnect via: `/compte/dev-login?email=user@yopmail.com`

Available test emails: `user@yopmail.com`, `contact_technique@yopmail.com`, `contact_metier@yopmail.com`, `editeur@yopmail.com`, `user10@yopmail.com`

## Duplication and complexity (exhale)

CI runs exhale against the merge base with `develop`; run it locally
before pushing:

```bash
bin/exhale dry --introduced-only --base origin/develop
bin/exhale complexity --base origin/develop
bin/exhale dry explain <IDENTITY> <IDENTITY>
bin/exhale complexity explain <Class#method>
```

`dry` finds structural duplication (methods, Rails DSL bodies, ERB
templates and fragments), the same shape up to names and literals:
score 0.80, at least 4 lines and 20 normalized nodes; specs, `config/`
and `db/` are ignored. Each finding is labelled against the merge base:
`INTRODUCED` (the branch touched a copy), `SHIFTED` (the branch moved
the weights over the threshold), `ALREADY THERE` (on develop already).
Only the first two fail, while `--introduced-only` stays on.

`complexity` scores Cognitive Complexity and fails when a method rises
past the floor (8) or a new one is above it. Existing complexity never
blocks.

A finding means folding the copy into the original the hint names, or
splitting the method. A copy that must stay goes into `contract/`, one
primitive per folder (`README.md` with a `covers` block,
`duplication.md` with `parallel` blocks, `complexity.md` with
`ceiling` blocks), under a heading that gives its reason. A `parallel`
block keeps the pairs between its references, listed one method per
line (class globs only, no method glob); two reasons make two blocks.
A clause that names no code or keeps nothing anymore fails the run.
Touching `contract/` takes a pull request out of every `REVIEW.md`
rule.

exhale requires bigdecimal 3.x, hence the pin in the `Gemfile`.

exhale parses ERB with Herb, stricter than ERB itself: one template it
can't read makes the whole run exit 2. Keep templates parseable:

- every HTML tag closed by the same tag in the same scope: no `<div>`
  opened before a `<% ... do %>` and closed inside it, no stray `</p>`;
- no two unclosed blocks in one ERB tag, such as
  `<% if records.each do |record| %>`;
- no empty `.rb` or `.html.erb` file;
- no Ruby hash shorthand closing an ERB tag (`<%= render 'x', foo: %>`):
  write `render('x', foo:)` or give the value.

## Sentry / Production Errors

Pour accéder aux erreurs de production ou si l'utilisateur mentionne Sentry, utiliser les scripts à la racine du repo : `../bin/sentry/` (voir `../bin/sentry/README.md`). Toujours passer `-P siade-site` (ou `SENTRY_PROJECT=siade-site`) — le défaut est `siade-backend`.
