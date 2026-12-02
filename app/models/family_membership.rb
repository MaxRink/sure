class FamilyMembership < ApplicationRecord
  ROLES = %w[admin member guest].freeze

  belongs_to :user
  belongs_to :family

  validates :role, inclusion: { in: ROLES }
  validates :user_id, uniqueness: { scope: :family_id }

  def admin?
    role == "admin"
  end

  # Join flow for existing users (docs/multi-family.md): the pending
  # invitations addressed to `user` for families they are not a member of.
  # Upstream's invitation paths never change an existing account; this is the
  # fork's only way for one to join another family.
  def self.pending_invitations_for(user)
    email = user.email.to_s.strip.downcase
    scope = Invitation.pending.includes(:family, :inviter).order(:created_at)
    scope = Invitation.encryption_ready? ? scope.where(email: email) : scope.where("LOWER(email) = ?", email)
    scope.reject { |invitation| user.member_of?(invitation.family) }
  end

  # Creates the membership only when `user` accepts the invitation explicitly.
  # The home family, the global role and account shares stay unchanged.
  # Returns false when the invitation is no longer valid for this user.
  def self.accept_invitation(invitation, user)
    invitation.with_lock do
      next false unless invitation.pending?
      next false unless invitation.email.to_s.casecmp?(user.email.to_s.strip)
      next false if user.member_of?(invitation.family)
      # The inviter's authority must still hold when the user accepts.
      next false unless invitation.inviter&.admin_for?(invitation.family)

      user.family_memberships.create!(family: invitation.family, role: invitation.role)
      invitation.update!(accepted_at: Time.current)
      true
    end
  end
end
