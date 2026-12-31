class Admin::UsersController < AdminController
  skip_before_action :require_recent_authentication, only: :stop_impersonating

  def index
    downcase_params if params[:q].present?
    @q = User.includes(:editor).ransack(params[:q])
    @users = @q.result(distinct: true).page(params[:page])
  end

  def edit
    @user = User.find(params.expect(:id))
    @editors = Editor.all
    @providers = provider_klass.all
  end

  def update
    @user = User.find(params.expect(:id))

    result = Admin::Users::Update.call(user: @user, user_params: user_update_params, admin: true_user, namespace:)

    if result.success?
      success_message(title: "Utilisateur #{@user.email} a bien été modifié")

      redirect_to admin_users_path
    else
      render :edit
    end
  end

  def impersonate
    user = User.find(params.expect(:id))

    impersonate_user(user)
    Admin::Impersonations::Start.call(admin: true_user, namespace:, user:)

    redirect_to authorization_requests_path
  end

  def stop_impersonating
    impersonated_user = current_user
    stop_impersonating_user
    Admin::Impersonations::Stop.call(admin: true_user, namespace:, user: impersonated_user) if impersonated_user != true_user

    redirect_to admin_users_path
  end

  private

  def user_params
    params.expect(user: [:editor_id, { provider_uids: [] }])
  end

  def user_update_params
    update_params = user_params
    update_params[:provider_uids] = [*update_params[:provider_uids]] | other_api_provider_uids
    update_params
  end

  def other_api_provider_uids
    @user.provider_uids - provider_klass.all.map(&:uid)
  end

  def downcase_params
    params[:q][:email_or_authorization_requests_siret_or_authorization_requests_external_id_eq] = params[:q][:email_or_authorization_requests_siret_or_authorization_requests_external_id_eq].downcase if params[:q][:email_or_authorization_requests_siret_or_authorization_requests_external_id_eq].present? # rubocop:disable Rails/StrongParametersExpect
  end
end
