# frozen_string_literal: true
# DO NOT EDIT — generated from commons/swagger/openapi-*.yaml by
# clients/ruby/bin/scaffold_resources. Edit the OpenAPI spec or the scaffold
# script instead.

module ApiParticulier
  module Resources
    class Dgefp
      def initialize(client)
        @client = client
      end

      # [FranceConnect] API Diplômes et certifications
      # Logical endpoint: /dgefp/diplomes_certifications/france_connect
      # Versions available: [3] — default: 3
      def diplomes_certifications(version: nil, recipient: nil, delegation_id: nil)
        path =
          case version || 3
          when 3
          "/v3/dgefp/diplomes_certifications/france_connect"
          else
            raise ArgumentError, "version #{version.inspect} not available for /dgefp/diplomes_certifications/france_connect; supported: [3]"
          end
        @client.get(path, params: { "recipient" => recipient, "delegation_id" => delegation_id }.compact)
      end

      # [Identité] API Diplômes et certifications
      # Logical endpoint: /dgefp/diplomes_certifications/identite
      # Versions available: [3] — default: 3
      def diplomes_certifications_identite(version: nil, recipient: nil, delegation_id: nil, nom_naissance:, prenoms:, annee_date_naissance:, mois_date_naissance:, jour_date_naissance:, sexe_etat_civil:, code_cog_insee_commune_naissance: nil)
        path =
          case version || 3
          when 3
          "/v3/dgefp/diplomes_certifications/identite"
          else
            raise ArgumentError, "version #{version.inspect} not available for /dgefp/diplomes_certifications/identite; supported: [3]"
          end
        @client.get(path, params: { "recipient" => recipient, "delegation_id" => delegation_id, "nomNaissance" => nom_naissance, "prenoms" => prenoms, "anneeDateNaissance" => annee_date_naissance, "moisDateNaissance" => mois_date_naissance, "jourDateNaissance" => jour_date_naissance, "sexeEtatCivil" => sexe_etat_civil, "codeCogInseeCommuneNaissance" => code_cog_insee_commune_naissance }.compact)
      end
    end
  end
end
