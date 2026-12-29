class Admin::ProviderMembersController < AdminController
  include Admin::ProviderScoped

  before_action :set_member, only: %i[edit update destroy]
  before_action :load_members, only: %i[index create]

  def index
    @new_member = ProviderMember.new(provider_uid: @provider.uid, kind: 'other', dashboard_access: true)
  end

  def edit; end

  def create
    result = Admin::ProviderMembers::Create.call(provider: @provider, email: member_params[:email], **member_context)

    if result.success?
      redirect_with(result, "#{result.user.email} ajouté aux membres du fournisseur #{@provider.name}")
    else
      @new_member = refused_member(result)
      render :index, status: :unprocessable_content
    end
  end

  def update
    result = Admin::ProviderMembers::Update.call(member: @member, **member_context)

    redirect_with(result, "#{@member.email} mis à jour")
  end

  def destroy
    result = Admin::ProviderMembers::Destroy.call(member: @member, admin: true_user, namespace:)

    redirect_with(result, "#{@member.email} retiré des membres du fournisseur #{@provider.name}")
  end

  private

  def set_member
    @member = ProviderMember.where(provider_uid: @provider.uid).find(params.expect(:id))
  end

  def load_members
    @members = ProviderMember.by_provider_uid([@provider.uid]).fetch(@provider.uid)
  end

  def member_params
    params.expect(provider_member: %i[email kind dashboard_access])
  end

  def member_context
    { kind: member_params[:kind], dashboard_access:, admin: true_user, namespace: }
  end

  def dashboard_access
    ActiveModel::Type::Boolean.new.cast(member_params[:dashboard_access])
  end

  def refused_member(result)
    ProviderMember.new(user: result.user, provider_uid: @provider.uid, kind: member_params[:kind], dashboard_access:).tap do |member|
      member.errors.add(:email, result.message)
    end
  end

  def redirect_with(result, title)
    flash_result(result, title)

    redirect_to admin_provider_dashboard_members_path(@provider.uid)
  end
end
