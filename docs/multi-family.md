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
invitation role. Upstream's invitation paths never change an existing
account. The fork adds a consent-based join flow for existing users: an
invitation for an existing user's email shows up under Settings > Families
(with a count in the settings menu) for that user only. The membership is
created only when the user presses Accept, with the invitation role; Decline
deletes the invitation. Accepting keeps the home family, the global role and
all account shares unchanged: accounts of the new family are shared by their
owners as usual. An impersonating admin cannot answer an invitation, and an
invitation whose inviter is no longer an admin of the family is refused.
Self-hosted instances send no invitation email, so the invited user has to
open Settings > Families. The legacy `family` association remains available
for background jobs and compatibility code.

The intended initial layout is one private family plus two WG families. Keep
invitations disabled during rollout until the native family list and API access
tests have passed against the deployed image.
