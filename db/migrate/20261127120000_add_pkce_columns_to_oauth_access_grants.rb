# force_pkce only verifies a code_verifier when the grant can store the
# challenge; without these columns Doorkeeper refuses public clients outright.
class AddPkceColumnsToOauthAccessGrants < ActiveRecord::Migration[8.1]
  # if_not_exists: databases of the MaxRink/sure fork already have both
  # columns from its own 20261124190000_enable_pkce migration.
  def change
    add_column :oauth_access_grants, :code_challenge, :string, if_not_exists: true
    add_column :oauth_access_grants, :code_challenge_method, :string, if_not_exists: true
  end
end
