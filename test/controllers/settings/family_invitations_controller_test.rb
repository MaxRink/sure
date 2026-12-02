require "test_helper"

class Settings::FamilyInvitationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:family_member)
    @family = families(:empty)
    inviter = users(:empty)
    inviter.family_memberships.find_or_create_by!(family: @family) { |m| m.role = "admin" }
    @invitation = @family.invitations.create!(email: @user.email, role: "member", inviter: inviter)
  end

  test "the invited user sees the invitation and joins only on accept" do
    sign_in @user

    get settings_families_url
    assert_response :success
    assert_select "#family-invitations", text: /#{Regexp.escape(@family.name)}/
    assert_not @user.member_of?(@family)

    post accept_settings_family_invitation_url(@invitation)

    assert_redirected_to settings_families_url
    assert_equal "member", @user.membership_for(@family).role
    assert_equal users(:family_member).family_id, @user.reload.family_id
    assert @invitation.reload.accepted_at.present?
  end

  test "the invited user can decline without joining" do
    sign_in @user

    assert_no_difference("FamilyMembership.count") do
      delete settings_family_invitation_url(@invitation)
    end

    assert_redirected_to settings_families_url
    assert_not Invitation.exists?(@invitation.id)
  end

  test "another user cannot accept or decline the invitation" do
    sign_in users(:family_admin)

    assert_no_difference("FamilyMembership.count") do
      post accept_settings_family_invitation_url(@invitation)
    end
    assert_response :not_found

    delete settings_family_invitation_url(@invitation)
    assert_response :not_found
    assert Invitation.exists?(@invitation.id)
  end

  test "an admin who impersonates the invited user cannot accept for them" do
    impersonation = impersonation_sessions(:in_progress)
    assert_equal @user, impersonation.impersonated
    sign_in impersonation.impersonator
    impersonation.impersonator.sessions.order(:created_at).last.update!(active_impersonator_session: impersonation)

    assert_no_difference("FamilyMembership.count") do
      post accept_settings_family_invitation_url(@invitation)
    end

    assert_redirected_to settings_families_url
    assert_not @user.member_of?(@family)
    assert_nil @invitation.reload.accepted_at
  end
end
