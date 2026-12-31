# Plafond journalier par habilitation

Ticket : APIM-152. Les limites de Rack::Attack sont à la minute : un jeton
volé peut faire des centaines de milliers d'appels par jour. Le plafond
journalier borne les appels d'une habilitation par endpoint et au total,
pour tous les jetons, safelist compris.

## Blocage

Avant l'appel, `DailyCapMiddleware` lit les compteurs de l'endpoint et du
total de l'API (un `MGET`). L'endpoint est reconnu avec le verbe de la
requête (`recognize_path`) : un POST ne consomme pas le plafond du GET. Si
l'un des compteurs a atteint son plafond, il répond 429 sans appeler
l'application : code d'erreur `00431` (nomenclature publique,
`Errors::BaselineErrors#platform`), `meta.limite_journaliere`,
`meta.reinitialisation`, `meta.retry_in` et `Retry-After` jusqu'à minuit,
heure de Paris, calculés sur le jour d'arrivée de l'appel. Le middleware
est placé avant `RateLimitHeadersMiddleware` : la réponse ne porte pas les
en-têtes `RateLimit-*` de la limite par minute, que les SDK officiels
liraient en priorité (ils se rabattent alors sur `meta.retry_in`). Sur API
Particulier v2 (format `flat`), seul le message est rendu. Le premier refus
du jour pour une habilitation et un plafond écrit une ligne de log
`daily_cap.blocked` et un avertissement Sentry (« Call blocked, daily cap
of … »). Pas de security event : `commons/security_events.yml` est un
contrat avec le CISRT.

Deux appels simultanés peuvent passer le plafond de quelques unités : la
lecture précède l'appel, l'incrément le suit.

## Paliers

`commons/data/daily_caps.yml` (lien `config/daily_caps.yml`) :

- `tiers` : un défaut par famille de données, chaque `operation_id`
  authentifié dans exactement un palier. `spec/services/daily_caps_spec.rb`
  échoue si un endpoint authentifié n'a pas de palier ;
- `totals` : le plafond total d'une habilitation, tous endpoints
  confondus, propre à chaque API (compteur `api_entreprise_total` ou
  `api_particulier_total`).

Hors plafond : l'introspection (`introspect`), `privileges` et le serveur
MCP, qui garde son propre throttle.

Changer une valeur ne demande que ce fichier et un déploiement.

## Exceptions

Un admin relève un plafond d'une habilitation depuis son onglet Sécurité
du back-office (table `daily_cap_exceptions`, écrite par site) : un
endpoint ou le total de son API, une limite au-dessus du défaut, une
fenêtre datée d'un an au plus, une raison prise dans `exception_reasons`
du même fichier (commentaire obligatoire pour « Autre »). Deux exceptions
d'une habilitation ne se chevauchent pas sur un même plafond. Chaque ajout
et retrait est tracé dans le journal admin.

Une exception sur un endpoint relève aussi le total de son API d'autant ;
une exception sur le total ne s'applique que si elle va plus haut. Une
exception que le défaut a rattrapée (défaut relevé depuis) est ignorée. Les exceptions ne sont lues
qu'au-delà d'un plafond par défaut, pour ne pas ajouter de requête aux
appels ordinaires ; une base indisponible met le plafond en pause comme un
Redis en échec.

## Comptage

- Après la réponse, dans le middleware placé derrière Rack::Attack : un
  appel refusé par une limite par minute, une IP, une suspension ou le
  plafond lui-même n'est pas compté. L'appel est compté sur le jour où il est arrivé, et une
  erreur levée par l'application (400 rendue plus haut) est comptée avec
  son statut.
- Compté : tout appel d'un jeton résolu (jeton d'habilitation, jeton
  éditeur avec ou sans délégation) sur un endpoint qui a un palier, 4xx
  et cache compris, les boucles cassées étant à 0-1 % de succès. Exclus :
  les erreurs fournisseur (500, 502, 503, 504), les appels sans jeton
  résolu (FranceConnect, fichiers proxifiés).
- Clé : le discriminateur de `RateLimitingService` (l'habilitation,
  partagée entre son jeton et ses délégations, sinon `editor:<id>` ou
  `token:<id>`), l'`operation_id` ou `total`, et le jour de Paris. Un
  `INCR` par compteur, en pipeline, dans le Redis de cache
  (`CACHE_REDIS_URL`), par un pool à lui : timeout de 50 ms, sans
  reconnexion ni rejeu, pour qu'un Redis lent ne retienne pas la réponse et
  qu'un rejeu ne compte pas deux fois. La remise à zéro suit le jour de
  Paris ; les compteurs expirent le lendemain à minuit (une clé par
  habilitation active, endpoint appelé et jour, plus son total).
- Redis ou base en échec : l'appel est servi sans contrôle ni compte, le
  plafond se met en pause 30 secondes et Sentry reçoit un avertissement
  (`daily_cap_paused`). Une configuration cassée a le même effet. La lecture
  des exceptions est bornée à 100 ms (`statement_timeout`). L'API ne tombe
  jamais à cause d'un compteur.
