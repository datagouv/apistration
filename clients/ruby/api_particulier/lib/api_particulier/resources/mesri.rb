# frozen_string_literal: true
# DO NOT EDIT — generated from commons/swagger/openapi-*.yaml by
# clients/ruby/bin/scaffold_resources. Edit the OpenAPI spec or the scaffold
# script instead.

module ApiParticulier
  module Resources
    class Mesri
      def initialize(client)
        @client = client
      end

      # [FranceConnect] Statut étudiant
      # Logical endpoint: /mesri/statut_etudiant/france_connect
      # Versions available: [3, 4] — default: 4
      def statut_etudiant(version: nil, recipient: nil, delegation_id: nil)
        path =
          case version || 4
          when 3
          warn "[DEPRECATED] /v3/mesri/statut_etudiant/france_connect (#statut_etudiant): marked deprecated in the OpenAPI spec.", uplevel: 1
          "/v3/mesri/statut_etudiant/france_connect"
          when 4
          "/v4/mesri/statut_etudiant/france_connect"
          else
            raise ArgumentError, "version #{version.inspect} not available for /mesri/statut_etudiant/france_connect; supported: [3, 4]"
          end
        @client.get(path, params: { "recipient" => recipient, "delegation_id" => delegation_id }.compact)
      end

      # [Identité] Statut étudiant
      # Logical endpoint: /mesri/statut_etudiant/identite
      # Versions available: [3, 4] — default: 4
      def statut_etudiant_identite(version: nil, recipient: nil, delegation_id: nil, nom_naissance:, prenoms:, annee_date_naissance:, mois_date_naissance:, jour_date_naissance:, sexe_etat_civil:, code_cog_insee_commune_naissance: nil, nom_commune_naissance: nil, code_cog_insee_departement_naissance: nil)
        path =
          case version || 4
          when 3
          warn "[DEPRECATED] /v3/mesri/statut_etudiant/identite (#statut_etudiant_identite): marked deprecated in the OpenAPI spec.", uplevel: 1
          "/v3/mesri/statut_etudiant/identite"
          when 4
          "/v4/mesri/statut_etudiant/identite"
          else
            raise ArgumentError, "version #{version.inspect} not available for /mesri/statut_etudiant/identite; supported: [3, 4]"
          end
        @client.get(path, params: { "recipient" => recipient, "delegation_id" => delegation_id, "nomNaissance" => nom_naissance, "prenoms" => prenoms, "anneeDateNaissance" => annee_date_naissance, "moisDateNaissance" => mois_date_naissance, "jourDateNaissance" => jour_date_naissance, "sexeEtatCivil" => sexe_etat_civil, "codeCogInseeCommuneNaissance" => code_cog_insee_commune_naissance, "nomCommuneNaissance" => nom_commune_naissance, "codeCogInseeDepartementNaissance" => code_cog_insee_departement_naissance }.compact)
      end

      # [INE] Statut étudiant
      # Logical endpoint: /mesri/statut_etudiant/ine
      # Versions available: [3, 4] — default: 4
      def ine(version: nil, recipient: nil, delegation_id: nil, ine:)
        path =
          case version || 4
          when 3
          warn "[DEPRECATED] /v3/mesri/statut_etudiant/ine (#ine): marked deprecated in the OpenAPI spec.", uplevel: 1
          "/v3/mesri/statut_etudiant/ine"
          when 4
          "/v4/mesri/statut_etudiant/ine"
          else
            raise ArgumentError, "version #{version.inspect} not available for /mesri/statut_etudiant/ine; supported: [3, 4]"
          end
        @client.get(path, params: { "recipient" => recipient, "delegation_id" => delegation_id, "ine" => ine }.compact)
      end
    end
  end
end
