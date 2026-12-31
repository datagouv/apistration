module SecurityReviewsHelper
  SORT_LABELS = { 'gravite' => 'Gravité', 'appels' => "Nombre d'appels" }.freeze
  PROBLEM_LABELS = {
    'follow_up' => 'À suivre',
    'foreign_calls' => "Appels depuis l'étranger",
    'wide_range' => "Plage d'IP trop large",
    'silent_token' => 'Jeton sans appel',
    'unlinked_editor' => 'Éditeur probable',
    'no_ip_list' => "Pas de liste d'IP"
  }.freeze
  PROBLEM_PROBLEMS = {
    'follow_up' => 'Marquée « à suivre » par un admin',
    'foreign_calls' => "Appels depuis l'étranger",
    'wide_range' => "Plage d'IP trop large",
    'silent_token' => 'Jeton valide sans appel depuis 90 jours',
    'unlinked_editor' => 'Éditeur probable, sans délégation',
    'no_ip_list' => "Pas de liste d'IP : appels acceptés de partout"
  }.freeze
  PROBLEM_ACTIONS = {
    'follow_up' => ['Modifier le suivi', { onglet: 'securite', anchor: 'suivi' }],
    'foreign_calls' => ['Saisir les IP autorisées', { onglet: 'securite', anchor: 'ip-autorisees' }],
    'wide_range' => ["Réduire la plage d'IP", { onglet: 'securite', anchor: 'ip-autorisees' }],
    'silent_token' => ['Voir les jetons', { onglet: 'informations', anchor: 'jetons' }],
    'unlinked_editor' => ['Créer la délégation', { onglet: 'informations', anchor: 'delegations' }],
    'no_ip_list' => ['Saisir les IP autorisées', { onglet: 'securite', anchor: 'ip-autorisees' }]
  }.freeze

  PROBLEM_REOPENINGS = {
    'foreign_calls' => ", ou dès qu'un appel viendra d'un autre pays",
    'wide_range' => ", ou dès qu'une autre plage trop large sera saisie",
    'silent_token' => ', ou dès que le jeton sera prolongé',
    'unlinked_editor' => ", ou dès qu'un autre éditeur sera probable",
    'no_ip_list' => ", ou dès qu'un autre jeton ou éditeur pourra appeler sans liste"
  }.freeze

  def security_review_filters
    params.permit(:search, :problem, :tri, :page).to_h.compact_blank.symbolize_keys
  end

  def security_problem_action(authorization_request, problem)
    label, target = PROBLEM_ACTIONS.fetch(problem.key)
    editor = problem.editor if problem.key == 'wide_range'

    link_to editor ? admin_editor_path(editor, onglet: 'security') : admin_authorization_request_path(authorization_request, target), class: 'fr-btn fr-btn--sm fr-btn--secondary' do
      editor_profile_action_label(label, security_review_title(authorization_request))
    end
  end

  def security_review_title(authorization_request)
    authorization_request.intitule.presence || 'Sans intitulé'
  end

  def security_problem_facts(problem)
    public_send(:"#{problem.key}_facts", problem)
  end

  def follow_up_facts(problem)
    [problem.note]
  end

  def foreign_calls_facts(problem)
    countries = problem.facts.map { |code| t("countries.#{code}", default: code) }.to_sentence

    ["#{security_calls_count(problem.calls_count)} hors de France sur 90 jours (#{security_share(problem.share)}) : #{countries}"]
  end

  def wide_range_facts(problem)
    problem.ranges.map do |range|
      "#{range.cidr}#{" (éditeur délégué #{range.editor.name})" if range.editor} autorise #{number_with_delimiter(range.size)} adresses"
    end
  end

  def silent_token_facts(problem)
    ["#{problem.silent_tokens_count} de ses #{pluralize(problem.tokens_count, 'jeton actif', plural: 'jetons actifs')} sans appel depuis 90 jours, valide jusqu'au #{l(problem.last_expiration)}"]
  end

  def unlinked_editor_facts(problem)
    by_ip = problem.shares_by_editor.map { |editor, share| "#{security_share(share)} des appels depuis les IP de #{editor.name}, sans délégation" }
    by_demarche = ("Démarche rattachée à #{problem.editor_by_demarche.name}, sans délégation" if problem.editor_by_demarche)

    [*by_ip, by_demarche].compact
  end

  def no_ip_list_facts(problem)
    by_tokens = ("Aucune liste sur l'habilitation, ni sur un éditeur délégué, ni sur #{unlisted_tokens_label(problem)}" if problem.unlisted_tokens_count.positive?)
    by_editors = problem.editors.map { |editor| "Aucune liste sur l'éditeur délégué #{editor.name}, ni sur son jeton éditeur" }

    [by_tokens, *by_editors].compact
  end

  def security_calls_count(count)
    "#{number_with_delimiter(count)} #{count > 1 ? 'appels' : 'appel'}"
  end

  private

  def unlisted_tokens_label(problem)
    return "#{problem.unlisted_tokens_count} de ses #{problem.tokens_count} jetons actifs" if problem.unlisted_tokens_count < problem.tokens_count

    problem.tokens_count == 1 ? 'son jeton actif' : "ses #{problem.tokens_count} jetons actifs"
  end

  def security_share(share)
    return 'moins de 0,1 %' if share < 0.001

    number_to_percentage(share * 100, precision: 1, strip_insignificant_zeros: true, format: '%n %')
  end
end
