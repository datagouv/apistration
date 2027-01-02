# Format des lignes logstash des security events

Contrat avec le CISRT (SOC DINUM), qui écrit ses règles de détection à
partir de ce format et du catalogue `security_events.yml`. Toute
modification se signale au CISRT avant d'être déployée.

## Principe

Une ligne JSON par requête HTTP, et une par security event, avec le même
schéma partout dans une application (`type` `admin` pour le site,
`siade` pour l'API) :

- une requête sans event écrit une ligne, tag `request`, sans
  `security_event_index` ni `security_events` ;
- une requête qui émet N events écrit N lignes `request` complètes,
  identiques sauf `security_event_index` (0 à N-1) et `security_events`,
  qui ne contient qu'un event : le SIEM ne lit que `security_events[0]` ;
- un event émis hors contrôleur (job du site, Rack::Attack de siade avant
  tout contrôleur) écrit une ligne tag `security_event`, avec les mêmes
  champs : ceux de la requête quand il y en a une (`request_id`, `ip`,
  `method`, `path`, `user_agent_raw`, et `domain` dans siade), les autres
  à `null`, et `security_event_index` 0. Seuls les champs de mesure
  (`duration`, `view`, `db`, `location`) et les champs d'appel API de
  siade en sont absents.

Aucune ligne n'a besoin d'une autre pour être comprise : pas de jointure
sur `request_id`. Une requête qui lève une erreur rendue par la page d'erreur écrit en
plus la ligne `request` du contrôleur d'erreur, avec son propre `user`.

## Champs d'une ligne

| Champ | Contenu |
|---|---|
| `type` | `admin` (site) ou `siade` |
| `tags` | `["request"]`, `["request", "exception"]` ou `["security_event"]` |
| `method`, `path`, `format` | requête HTTP, `path` sans query string |
| `controller`, `action`, `route` | action Rails qui a traité la requête |
| `status` | statut HTTP de la réponse |
| `request_id` | identifiant de la requête, commun à ses N lignes |
| `ip` | IP du client, en clair |
| `user_agent_raw` | user agent brut |
| `parameters` | paramètres de la requête, filtrés (secrets masqués, webhooks DataPass v2 réduits à `event`, `model_type`, `model_id`, `fired_at`) |
| `user` | site seulement : `{email, role}` de l'identité sous laquelle tourne la requête, plus `editor_name` et `editor_siret` pour un membre d'éditeur, voir plus bas |
| `security_event_index` | rang de l'event dans la requête, à partir de 0 |
| `security_events` | tableau d'un seul event : `event`, `actor`, `target`, `details` |
| `source`, `@timestamp`, `@version` | ajoutés par logstasher, `@timestamp` à l'écriture de chaque ligne : les N lignes d'une requête peuvent différer de quelques millisecondes |

siade ajoute ses champs d'appel API (`api`, `api_version`, `editor_id`,
`recipient`…), inchangés.

### `user` et `actor`

`user` est l'identité de la requête : l'utilisateur connecté (celui dont
un admin a pris l'identité, pendant une impersonation, l'admin étant dans
`details.impersonated_by` des events), `datapass` sur ses webhooks,
`anonymous` sinon. Rôles : `admin`, `editor`, `user`, `datapass`,
`api_client`, `anonymous`. Il vaut l'identité posée au début de la
requête, lue à l'écriture de la ligne : la requête de connexion réussie
reste `anonymous`, celle de déconnexion porte encore l'utilisateur, et
celle où la session expire devient `anonymous` (l'event
`auth.session.closed` garde l'utilisateur pour `actor`).

`actor` est l'auteur de l'action de l'event et peut différer de `user` :
sur un login refusé, `user` est `anonymous` et `actor` la personne qui a
tenté de se connecter. Exception : un admin déjà connecté qui confirme
son identité pour rouvrir `/admin`. `user` y porte alors l'identité de sa
session, que l'authentification réussisse ou soit refusée (motif
`stale_authentication` compris) ; pendant une impersonation, c'est la
personne dont il a pris l'identité, sans `impersonated_by`. `actor` reste
le compte authentifié auprès de ProConnect. Comme `user`, `actor` porte `editor_name` et
`editor_siret` quand la personne est membre d'un éditeur (`actor_fields`
au catalogue).

siade n'a pas de `user` : l'acteur y est toujours le client API
(`api_client`), identifié par ses champs d'appel.

### `target`

`type` et `id` (interne), plus des identifiants lisibles selon le type,
déclarés sous `target_types` au catalogue, pour identifier la cible sans
lire `details` : `email` d'un `user`, `name` et `siret` d'un `editor`,
`datapass_id` d'une `authorization_request` ou d'un `token`,
`editor_name` et `editor_siret` d'un `editor_token`, les deux plus
`datapass_id` d'une `editor_delegation`. Un champ inconnu
(SIRET absent, token illisible) est omis.

### `details.outcome`

Toujours présent : `success` par défaut, `denied` sur un refus, avec
`details.reason`.

## Exemple

Approbation DataPass, qui émet 5 events : 5 lignes de même `request_id`,
d'index 0 à 4 (`integration.datapass_webhook.received`, trois
`access.role.granted`, `token.api_token.created`). La première :

```json
{
  "type": "admin",
  "tags": ["request"],
  "method": "POST",
  "path": "/api/datapass/v2/api_entreprise/webhook",
  "format": "html",
  "controller": "api/datapass_webhooks_v2",
  "action": "api_entreprise",
  "route": "api/datapass_webhooks_v2#api_entreprise",
  "status": 200,
  "request_id": "45c77060-eac3-4583-b45d-d887b0e4bfce",
  "ip": "203.0.113.4",
  "user_agent_raw": "DataPass/2.0",
  "parameters": {"event": "approve", "model_type": "authorization_request/api_entreprise", "model_id": 1, "fired_at": 1796812385},
  "user": {"email": null, "role": "datapass"},
  "security_event_index": 0,
  "security_events": [
    {
      "event": "integration.datapass_webhook.received",
      "actor": {"email": null, "role": "datapass"},
      "target": {"type": "authorization_request", "id": null, "datapass_id": "1"},
      "details": {"outcome": "success", "webhook_event": "approve", "fired_at": "2026-12-09T11:33:05.000+01:00", "datapass_id": "1"}
    }
  ],
  "source": "…",
  "@timestamp": "…",
  "@version": "1"
}
```

Appel siade refusé par Rack::Attack (IP hors liste du token) :

```json
{
  "type": "siade",
  "tags": ["security_event"],
  "method": "GET",
  "path": "/v3/opqibi/unites_legales/123456789/certification_ingenierie",
  "format": null,
  "controller": null,
  "action": null,
  "route": null,
  "status": null,
  "request_id": "c03bb4b3-442c-475d-aa44-1525638c3b7b",
  "ip": "8.8.8.8",
  "domain": "localtest.me",
  "user_agent_raw": "curl/8.0",
  "parameters": null,
  "security_event_index": 0,
  "security_events": [
    {
      "event": "api.request.blocked",
      "actor": {"email": null, "role": "api_client"},
      "target": {"type": "token", "id": "aec3e113-65db-4809-becb-0d018935c676", "datapass_id": "4242"},
      "details": {"outcome": "denied", "reason": "ip_not_allowed", "rule": "IP whitelist", "jti": "aec3e113-65db-4809-becb-0d018935c676", "credential_type": "token", "datapass_id": "4242", "ip": "8.8.8.8", "method": "GET", "path": "/v3/opqibi/unites_legales/123456789/certification_ingenierie", "user_agent": "curl/8.0"}
    }
  ],
  "source": "…",
  "@timestamp": "…",
  "@version": "1"
}
```

## Côté siade : fluentd

fluentd insère chaque ligne du logstash siade dans `access_logs` (stats
de consommation, premier usage des tokens, pings). Son filtre écarte les
lignes dont `tags` contient `security_event` et celles dont
`security_event_index` vaut 1 ou plus, pour qu'une requête reste une
seule ligne d'`access_logs`. `tags` et `security_event_index` sont donc
aussi un contrat avec ce filtre.
