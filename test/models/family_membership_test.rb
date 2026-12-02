require "test_helper"

class FamilyMembershipTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_member)
    @home = @user.family
    @other = families(:empty)
    @user.family_memberships.find_or_create_by!(family: @home, role: "member")
  end

  test "a user can select a second family without changing home ownership" do
    membership = @user.family_memberships.create!(family: @other, role: "admin")
    session = @user.sessions.build(data: {})
    Current.session = session

    Current.select_family!(@other)

    assert_equal @other, Current.family
    assert_equal @home.id, @user.reload.family_id
    assert_equal membership.family_id, @user.membership_for(@other).family_id
  end

  test "a user cannot select a family where they are not a member" do
    outsider_family = Family.create!(name: "Outsider test family", currency: "USD")
    Current.session = @user.sessions.build(data: {})

    assert_raises(ArgumentError) { Current.select_family!(outsider_family) }
    assert_equal @home, Current.family
  end

  test "the active family is persisted only on an existing web session" do
    @user.family_memberships.create!(family: @other, role: "member")
    session = @user.sessions.create!(data: {})
    Current.session = session

    Current.select_family!(@other)

    assert_equal @other.id.to_s, session.reload.data["active_family_id"].to_s
  end

  test "family role checks do not use the user's home role" do
    @user.update!(role: "admin")
    @user.family_memberships.find_by!(family: @home).update!(role: "admin")
    @user.family_memberships.create!(family: @other, role: "member")

    assert @user.admin_for?(@home)
    assert_not @user.admin_for?(@other)
    assert @user.member_for?(@other)

    @user.membership_for(@other).update!(role: "guest")
    assert_not @user.member_for?(@other)
    assert_not @user.admin_for?(@other)
  end

  test "selecting a family never changes the home role or family" do
    @user.update!(role: "admin")
    @user.family_memberships.create!(family: @other, role: "guest")
    Current.session = @user.sessions.build(data: {})

    Current.select_family!(@other)

    assert_equal @home.id, @user.reload.family_id
    assert_equal "admin", @user.role
    assert_equal "guest", @user.membership_for(@other).role
  end

  test "an invitation adds a membership only when the invited user accepts it" do
    invitation = invite(@user, role: "guest")

    assert_includes FamilyMembership.pending_invitations_for(@user), invitation
    assert_not @user.member_of?(@other), "no membership before acceptance"

    assert FamilyMembership.accept_invitation(invitation, @user)

    assert_equal "guest", @user.membership_for(@other).role
    assert_equal @home.id, @user.reload.family_id
    assert_equal "member", @user.role
    assert invitation.reload.accepted_at.present?
    assert_empty FamilyMembership.pending_invitations_for(@user)
  end

  test "an invitation cannot be accepted twice, by another user, or after it expired" do
    invitation = invite(@user)
    other_user = users(:family_admin)

    assert_not FamilyMembership.accept_invitation(invitation, other_user)
    assert_not other_user.member_of?(@other)

    assert FamilyMembership.accept_invitation(invitation, @user)
    assert_no_difference("FamilyMembership.count") do
      assert_not FamilyMembership.accept_invitation(invitation.reload, @user)
    end

    expired = invite(users(:family_admin))
    expired.update_columns(expires_at: 1.minute.ago)
    assert_not FamilyMembership.accept_invitation(expired, users(:family_admin))
  end

  test "an invitation is refused once its inviter is no longer an admin of the family" do
    invitation = invite(@user)
    invitation.inviter.family_memberships.find_or_initialize_by(family: @other).update!(role: "member")

    assert_not FamilyMembership.accept_invitation(invitation, @user)
    assert_not @user.member_of?(@other)
  end

  private

    def invite(user, role: "member")
      inviter = users(:empty)
      inviter.family_memberships.find_or_create_by!(family: @other) { |m| m.role = "admin" }
      @other.invitations.create!(email: user.email, role: role, inviter: inviter)
    end
end
