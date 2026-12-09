# Changelog

All notable changes to `api_particulier` (Ruby) are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/) and the project
adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added
- Statut étudiant MESRI : version 4 (défaut) qui ajoute à chaque admission
  l'objet `formation` (cursus, diplôme préparé, année dans la formation),
  scope `mesri_admission_formation`.

### Deprecated
- Statut étudiant MESRI v3 : dépréciée en faveur de la v4 (warning à l'appel).

## [0.6.0] - 2026-12-08

### Added
- Quotient familial CAF & MSA : version 4 (défaut) qui sépare la période de
  calcul (`annee_calcul` / `mois_calcul`, remplie pour la MSA, `null` pour la
  CAF) de la période de validité (`annee_validite` / `mois_validite`, remplie
  pour la CAF, `null` pour la MSA). La v3 reste appelable avec `version: 3`.

### Changed
- `dss.quotient_familial` et `dss.quotient_familial_identite` appellent la v4
  par défaut : sans `version:`, `annee_calcul` / `mois_calcul` valent `null`
  pour un allocataire CAF, dont la période arrive dans `annee_validite` /
  `mois_validite`.

### Deprecated
- Quotient familial CAF & MSA v3 : marquée dépréciée dans l'OpenAPI,
  `version: 3` émet un avertissement `[DEPRECATED]`.

## [0.5.0] - 2026-10-13

### Added
- `meta` et `links` sur les exceptions : objets `meta` et `links` de premier
  niveau de la réponse d'erreur, tels quels (vides en leur absence). Sur API
  Particulier, une `404` demandée avec `X-Generate-Proof` y porte la preuve
  d'une consultation sans résultat (`meta.verification_url`,
  `meta.verification_code`, `links.attestation_pdf`).

## [0.4.0] - 2026-09-07

### Added
- `errors(operation_id: nil)` — nomenclature des codes erreurs de l'API
  (préfixes fournisseurs, sous-codes communs, codes plateforme et erreurs par
  opération), endpoint public `/api/errors` (SPECS.md §9.6).
- CNOUS étudiant boursier : version 5 (défaut) avec le champ `ine` (scope
  `cnous_ine`), renvoyé pour toutes les modalités d'appel.
- `token.introspect(recipient: nil, delegation_id: nil)` — Introspection du jeton,
  `/v3/token/introspect`. Requires no audit parameter: a client built with a
  token alone can call it.

### Deprecated
- CNOUS étudiant boursier v4 : dépréciée en faveur de la v5 (warning à l'appel).

## [0.3.0] - 2026-07-13

### Added
- `ping`, `pings`, `ping_provider` methods for unauthenticated monitoring
  endpoints (SPECS.md §9.5). These use a dedicated public connection that
  skips auth and audit-parameter validation.

## [0.2.0] - 2026-06-01

### Added
- CNAV DSS : nouvel endpoint Allocation de Rentrée Scolaire (ARS)
  (`dss.allocation_rentree_scolaire_identite` /
  `dss.allocation_rentree_scolaire`), modalités identité
  pivot et FranceConnect.

## [0.1.2] - 2026-05-07

### Fixed
- CNAV DSS (`dss.*_identite`) : `code_cog_insee_pays_naissance` is
  required again — the 0.1.1 change was incorrect and has been reverted
  upstream.

## [0.1.1] - 2026-05-05

### Changed
- CNAF DSS (`dss.*_identite`) : `code_cog_insee_pays_naissance` is now
  optional, mirroring the upstream OpenAPI change that made the lieu de
  naissance attributes facultatifs.

## [0.1.0]

### Added
- Initial release — conforms to `clients/SPECS.md` §1–§20.
- `production` / `staging` environments with `base_url` override.
- `BearerToken` auth strategy with a pluggable `Auth::Strategy` seam.
- Client-level `default_params` with per-call override for `recipient`
  (Particulier does not require `context` / `object`).
- Local SIRET / SIREN validation before any HTTP call.
- `Response` value object (`data`, `links`, `meta`, `raw`, `http_status`,
  `headers`, `rate_limit`).
- Full JSON:API exception hierarchy matching `clients/SPECS.md` §6.
- `RateLimit-*` header parsing and `retry_after` on `RateLimitError`.
- Opt-in retry middleware via `faraday-retry`.
- 9 resource modules scaffolded from the OpenAPI spec, grouped by provider.
- Logging middleware redacts query strings by default (PII protection).
- `examples/{basic,error_handling,retry}.rb`.
