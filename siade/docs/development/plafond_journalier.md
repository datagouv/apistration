# Plafond journalier par habilitation

Ticket : APIM-152. Les limites de Rack::Attack sont à la minute : un jeton
volé peut faire des centaines de milliers d'appels par jour. Le plafond
journalier borne les appels d'une habilitation par endpoint et au total,
pour tous les jetons, safelist compris.

## Phase actuelle : mesure à blanc

`DailyCapMiddleware` compte et journalise, il ne refuse rien : aucune
réponse 429 ne vient de lui. Le blocage viendra dans une PR à part, avec son
code d'erreur, ses en-têtes et son security event.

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
appels ordinaires ; une base indisponible met la mesure en pause comme un
Redis en échec.

## Comptage

- Après la réponse, dans le middleware placé derrière Rack::Attack : un
  appel refusé par une limite par minute, une IP ou une suspension n'est
  pas compté. L'appel est compté sur le jour où il est arrivé, et une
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
  Paris ; les compteurs sont gardés 35 jours, la durée de la mesure
  (une clé par habilitation active, endpoint appelé et jour, plus son total).
- Redis en échec : l'appel est servi sans compte, la mesure se met en pause
  30 secondes et Sentry reçoit un avertissement
  (`daily_cap_measurement_paused`).

## Ce qui aurait été bloqué

À chaque appel au-delà d'un plafond, le middleware note le dépassement et
le plafond en vigueur (hash `<jour>:crossings`, gardé 35 jours), en un
seul aller-retour pour l'endpoint et le total ; le
premier du jour écrit une ligne de log `daily_cap.would_block`. Le rapport
d'un jour liste chaque dépassement, avec le plafond, le compte et le nombre
d'appels qui auraient été refusés (vide si le compteur a expiré) :

```bash
bin/rails 'daily_caps:report[2026-12-30]'
```
