# frozen_string_literal: true

class CreateForm22_1990nSubmissions < ActiveRecord::Migration[7.0]
  def change
    create_table :form22_1990n_submissions do |t|
      # ---------------------------------------------------------------------------
      # Encrypted form payload — stored as ciphertext + IV following the
      # attr_encrypted pattern used by InProgressForm and SavedClaim.
      # The plaintext `form_data` virtual attribute is never written to the DB.
      # ---------------------------------------------------------------------------
      t.text     :encrypted_form_data,     null: false
      t.text     :encrypted_form_data_iv,  null: false

      # ---------------------------------------------------------------------------
      # Submission ownership — references the authenticated user's UUID from MPI.
      # Nullable to support edge-case anonymous debugging records (never in prod).
      # ---------------------------------------------------------------------------
      t.uuid     :user_uuid,               null: true

      # ---------------------------------------------------------------------------
      # Lifecycle timestamps
      # ---------------------------------------------------------------------------
      t.datetime :submitted_at,            null: true
      # submitted_at is nil until the Sidekiq job successfully posts to BIP.

      # ---------------------------------------------------------------------------
      # BIP tracking
      # ---------------------------------------------------------------------------
      t.string   :bip_submission_id,       null: true
      # Populated by SubmitForm22_1990nJob after BIP acceptance.

      t.timestamps null: false
    end

    add_index :form22_1990n_submissions, :user_uuid
    add_index :form22_1990n_submissions, :submitted_at
    add_index :form22_1990n_submissions, :bip_submission_id, unique: true, where: 'bip_submission_id IS NOT NULL'
  end
end