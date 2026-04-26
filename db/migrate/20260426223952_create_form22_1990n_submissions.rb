# frozen_string_literal: true

class CreateForm22_1990nSubmissions < ActiveRecord::Migration[7.0]
  def change
    create_table :form22_1990n_submissions do |t|
      # User association — nullable so a record can be reconstructed
      # even if the user row is expunged during account deletion.
      t.uuid   :user_uuid, null: false

      # Unencrypted jsonb column kept for schema completeness.
      # In practice the application always reads/writes via the
      # attr_encrypted virtual attribute; this column is blank.
      t.jsonb  :form_data

      # KMS-encrypted columns — hold the actual PII payload.
      t.text   :encrypted_form_data,    null: true
      t.text   :encrypted_form_data_iv, null: true

      # NULL until the Sidekiq job successfully posts to Lighthouse.
      t.datetime :submitted_at, null: true

      t.timestamps null: false
    end

    add_index :form22_1990n_submissions, :user_uuid
    add_index :form22_1990n_submissions, :submitted_at
    add_index :form22_1990n_submissions,
              :created_at,
              name: 'index_form22_1990n_submissions_on_created_at'
  end
end