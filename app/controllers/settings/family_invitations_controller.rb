# Accept or decline an invitation to another family as an existing user
# (FamilyMembership.accept_invitation). Listed on Settings > Families.
class Settings::FamilyInvitationsController < ApplicationController
  before_action :require_invited_user!
  before_action :set_invitation

  def accept
    if FamilyMembership.accept_invitation(@invitation, Current.user)
      redirect_to settings_families_path, notice: "You joined #{family_name}. Switch to it below."
    else
      redirect_to settings_families_path, alert: "This invitation can no longer be accepted."
    end
  end

  def destroy
    @invitation.destroy!
    redirect_to settings_families_path, notice: "Invitation to #{family_name} declined."
  end

  private

    # Only the invited user decides, never an admin who impersonates them.
    def require_invited_user!
      return if Current.true_user == Current.user

      redirect_to settings_families_path, alert: "Only the invited user can answer an invitation."
    end

    def set_invitation
      @invitation = FamilyMembership.pending_invitations_for(Current.user).find { |invitation| invitation.id == params[:id] }
      raise ActiveRecord::RecordNotFound unless @invitation
    end

    def family_name
      @invitation.family.name.presence || "the family"
    end
end
