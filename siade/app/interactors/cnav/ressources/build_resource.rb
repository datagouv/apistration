class CNAV::Ressources::BuildResource < BuildResource
  RESSOURCE_TYPES = {
    revenus_activite: 'REVACT',
    revenus_remplacement: 'REVRPT',
    prestations_sociales: 'PRESOC'
  }.freeze

  DATE_FORMAT = '%Y-%m-%d'.freeze

  protected

  def resource_attributes
    {
      totaux_mensuels:,
      **RESSOURCE_TYPES.transform_values { |type| ressources_par_payeur(type) },
      periode:
    }
  end

  private

  def totaux_mensuels
    net_social = totaux_par_mois('montantsNetSocialParAnnee')
    net_fiscal = totaux_par_mois('montantsNetFiscalParAnnee')

    (net_social.keys | net_fiscal.keys).sort.map do |mois|
      {
        mois:,
        net_social: build_totaux(net_social[mois]),
        net_fiscal: build_totaux(net_fiscal[mois])
      }
    end
  end

  def totaux_par_mois(key)
    montants_par_mois(totaux_montants[key]).index_by { |montant| montant[:mois] }
  end

  def build_totaux(montant)
    montant ||= {}

    {
      revenus_activite: amount(montant['revenusActivites']),
      revenus_remplacement: amount(montant['revenusRemplacement']),
      prestations_sociales: amount(montant['prestationsSociales']),
      total: amount(montant['montantTotal'])
    }
  end

  def ressources_par_payeur(type)
    Array(json_body['ressources'])
      .select { |ressource| ressource['type'] == type }
      .flat_map { |ressource| Array(ressource['ressourcesParPayeur']) }
      .map { |ressource_par_payeur| build_ressource_par_payeur(ressource_par_payeur) }
  end

  def build_ressource_par_payeur(ressource_par_payeur)
    {
      payeur: {
        nom: ressource_par_payeur['nom'],
        siret: ressource_par_payeur['siret']
      },
      montants_mensuels: montants_par_mois(ressource_par_payeur['tableauRecapitulatifParAnnee']).sort_by { |montant| montant[:mois] }.map do |montant|
        {
          mois: montant[:mois],
          net_social: amount(montant['valeurMNS']),
          net_fiscal: amount(montant['valeurMNF'])
        }
      end
    }
  end

  def montants_par_mois(montants_par_annee)
    Array(montants_par_annee).flat_map do |montants_annee|
      Array(montants_annee['montantsParMois']).map do |montant|
        montant.merge(mois: format_mois(montant['mois']))
      end
    end
  end

  def format_mois(mois)
    Date.iso8601(mois.to_s).strftime('%Y-%m')
  end

  def amount(value)
    return if value.blank?

    decimal = BigDecimal(value.to_s)
    decimal.frac.zero? ? decimal.to_i : decimal.to_f
  end

  def periode
    {
      date_debut: parse_date('dateDebut')&.strftime(DATE_FORMAT),
      date_fin: parse_date('dateFin')&.end_of_month&.strftime(DATE_FORMAT)
    }
  end

  def parse_date(key)
    Date.parse(totaux_montants[key]) if totaux_montants[key].present?
  end

  def totaux_montants
    json_body['totauxMontants'] || {}
  end
end
