# Changelog

## Unreleased

- MESRI statut étudiant: add version 4 (new default) with a `formation`
  object on each admission (cursus, diploma, year within the formation,
  `mesri_admission_formation` scope); v3 is deprecated (call-time warning).

## 0.7.0

### Added
- Quotient familial CAF & MSA: version 4 (new default) splitting the calcul
  period (`annee_calcul` / `mois_calcul`, filled for the MSA, `null` for the
  CAF) from the validity period (`annee_validite` / `mois_validite`, filled
  for the CAF, `null` for the MSA). v3 stays callable with `version: 3`.

### Changed
- `dss.quotient_familial` and `dss.quotient_familial_identite` call v4 by
  default: without `version`, `annee_calcul` / `mois_calcul` are `null` for
  a CAF allocataire, whose period comes in `annee_validite` /
  `mois_validite`.

### Deprecated
- Quotient familial CAF & MSA v3: marked deprecated in the OpenAPI spec,
  `version: 3` emits a `[DEPRECATED]` `DeprecationWarning`.

## 0.6.0

### Changed
- **Breaking**: requires Node.js >= 22 (`engines.node`), Node.js 18 and 20
  being end-of-life. The build now targets `node22`. No change to the
  public API.

## 0.5.0

### Added
- `meta` and `links` on errors: the error response's top-level `meta` and
  `links` objects, verbatim (empty when absent). On API Particulier, a `404`
  requested with `X-Generate-Proof` carries the proof of a consultation
  without result there (`meta.verification_url`, `meta.verification_code`,
  `links.attestation_pdf`).

## 0.4.0

### Added
- `errors({ operationId })` — nomenclature des codes erreurs de l'API
  (préfixes fournisseurs, sous-codes communs, codes plateforme et erreurs par
  opération), endpoint public `/api/errors` (SPECS.md §9.6).
- CNOUS étudiant boursier: version 5 (new default) with the `ine` field
  (`cnous_ine` scope), returned for all call modalities;
  v4 is deprecated (call-time warning).
- `token.introspect({ recipient?, delegation_id? })` — Introspection du jeton,
  `/v3/token/introspect`. Requires no audit parameter: a client built with a
  token alone can call it.

## 0.3.0

### Added
- `ping()`, `pings()`, `pingProvider()` methods for unauthenticated monitoring
  endpoints (SPECS.md §9.5). These use a dedicated public connection that
  skips auth and audit-parameter validation.

## 0.2.0

- CNAV DSS: add Allocation de Rentrée Scolaire (ARS) endpoint
  (`dss.allocation_rentree_scolaire_identite` / `dss.allocation_rentree_scolaire`),
  identité pivot and FranceConnect modalities.

## 0.1.1

- Initial release
- 9 providers scaffolded from OpenAPI spec
- Full SPECS.md conformance: auth strategy, SIRET/SIREN validation, error hierarchy, rate limiting, retry middleware, logging with PII redaction
- Zero runtime dependencies (native `fetch`)
