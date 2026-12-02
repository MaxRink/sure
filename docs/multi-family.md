# Multi-family spaces

This fork keeps Sure's existing `users.family_id` as the user's home family
and adds `family_memberships` for additional spaces. A membership never moves
accounts, provider connections, transactions, or ownership records.

The active family is selected in the signed-in session and can be changed from
Settings > Families. API clients may send `X-Sure-Family-Id`; the server only
accepts a family where the authenticated user has a membership. An invalid or
non-member family returns `403` and never falls back to another user's data.

The migration backfills one membership from every existing home-family link.
Since upstream v2026.11.30 (#4758) an invitation only signs up a new account:
the invitation family becomes its home family and the membership gets the
invitation role. An invitation never changes an existing account, so an
existing user cannot join another family through it; a consent-based join
flow for existing users is not part of this fork yet. Until then a super
admin adds such a membership in the Rails console
(`FamilyMembership.create!(user:, family:, role:)`). The legacy `family`
association remains available for background jobs and compatibility code.

The intended initial layout is one private family plus two WG families. Keep
invitations disabled during rollout until the native family list and API access
tests have passed against the deployed image.
