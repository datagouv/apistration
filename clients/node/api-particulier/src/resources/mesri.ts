// DO NOT EDIT — generated from commons/swagger/openapi-*.yaml by
// clients/node/bin/scaffold-resources.ts

import type { ClientBase } from '../commons/client-base.js';

export class Mesri {
  private readonly client: ClientBase;

  constructor(client: ClientBase) {
    this.client = client;
  }

  /** [FranceConnect] Statut étudiant */
  async statut_etudiant(options: { version?: number; recipient?: string; delegation_id?: string } = {}) {
    const resolvedVersion = options.version ?? 4;
    const path = (() => {
      switch (resolvedVersion) {
      case 3:
        process.emitWarning('[DEPRECATED] /v3/mesri/statut_etudiant/france_connect (#statut_etudiant): marked deprecated in the OpenAPI spec.', 'DeprecationWarning');
        return `/v3/mesri/statut_etudiant/france_connect`;
      case 4:
        return `/v4/mesri/statut_etudiant/france_connect`;
        default:
          throw new Error(`version ${resolvedVersion} not available for /mesri/statut_etudiant/france_connect; supported: [3,4]`);
      }
    })();
    return this.client.get(path, { params: { 'recipient': options.recipient, 'delegation_id': options.delegation_id } });
  }

  /** [Identité] Statut étudiant */
  async statut_etudiant_identite(options: { version?: number; recipient?: string; delegation_id?: string; nom_naissance: string; prenoms: string[]; annee_date_naissance: string; mois_date_naissance: string; jour_date_naissance: string; sexe_etat_civil: string; code_cog_insee_commune_naissance?: string; nom_commune_naissance?: string; code_cog_insee_departement_naissance?: string }) {
    const resolvedVersion = options.version ?? 4;
    const path = (() => {
      switch (resolvedVersion) {
      case 3:
        process.emitWarning('[DEPRECATED] /v3/mesri/statut_etudiant/identite (#statut_etudiant_identite): marked deprecated in the OpenAPI spec.', 'DeprecationWarning');
        return `/v3/mesri/statut_etudiant/identite`;
      case 4:
        return `/v4/mesri/statut_etudiant/identite`;
        default:
          throw new Error(`version ${resolvedVersion} not available for /mesri/statut_etudiant/identite; supported: [3,4]`);
      }
    })();
    return this.client.get(path, { params: { 'recipient': options.recipient, 'delegation_id': options.delegation_id, 'nomNaissance': options.nom_naissance, 'prenoms': options.prenoms, 'anneeDateNaissance': options.annee_date_naissance, 'moisDateNaissance': options.mois_date_naissance, 'jourDateNaissance': options.jour_date_naissance, 'sexeEtatCivil': options.sexe_etat_civil, 'codeCogInseeCommuneNaissance': options.code_cog_insee_commune_naissance, 'nomCommuneNaissance': options.nom_commune_naissance, 'codeCogInseeDepartementNaissance': options.code_cog_insee_departement_naissance } });
  }

  /** [INE] Statut étudiant */
  async ine(options: { version?: number; recipient?: string; delegation_id?: string; ine: string }) {
    const resolvedVersion = options.version ?? 4;
    const path = (() => {
      switch (resolvedVersion) {
      case 3:
        process.emitWarning('[DEPRECATED] /v3/mesri/statut_etudiant/ine (#ine): marked deprecated in the OpenAPI spec.', 'DeprecationWarning');
        return `/v3/mesri/statut_etudiant/ine`;
      case 4:
        return `/v4/mesri/statut_etudiant/ine`;
        default:
          throw new Error(`version ${resolvedVersion} not available for /mesri/statut_etudiant/ine; supported: [3,4]`);
      }
    })();
    return this.client.get(path, { params: { 'recipient': options.recipient, 'delegation_id': options.delegation_id, 'ine': options.ine } });
  }
}
