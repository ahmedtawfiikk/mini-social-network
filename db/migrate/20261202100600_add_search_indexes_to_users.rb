# Searching part of a name or email (ILIKE '%sar%') cannot use a normal index.
# A trigram index (pg_trgm) can: it indexes every 3-letter piece of the text.
class AddSearchIndexesToUsers < ActiveRecord::Migration[8.1]
  def change
    enable_extension "pg_trgm"

    add_index :users, :name, using: :gin, opclass: :gin_trgm_ops, name: "index_users_on_name_trigram"
    add_index :users, :email, using: :gin, opclass: :gin_trgm_ops, name: "index_users_on_email_trigram"
  end
end
