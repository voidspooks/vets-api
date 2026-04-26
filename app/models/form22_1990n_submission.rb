# frozen_string_literal: true

# Persists a VA Form 22-1990n (NCS Education Benefits) submission.
#
# The form_data JSON is stored encrypted using the vets-api attr_encrypted
# pattern.  The plain `form_data` virtual attribute accepts a JSON string or
# Hash and is encrypted before write.
class Form22_1990nSubmission < ApplicationRecord
  # ---------------------------------------------------------------------------
  # Encryption — mirrors the pattern used by InProgressForm and SavedClaim.
  # The encryption key is resolved from Settings at runtime; the IV is stored
  # alongside the ciphertext in `encrypted_form_data_iv`.
  # ---------------------------------------------------------------------------
  attr_encrypted :form_data,
                 key:       Settings.db_encryption_key,
                 algorithm: 'aes-256-gcm',
                 attribute: 'encrypted_form_data'

  # ---------------------------------------------------------------------------
  # Validations
  # ---------------------------------------------------------------------------
  validates :form_data, presence: true

  # ---------------------------------------------------------------------------
  # Scopes
  # ---------------------------------------------------------------------------
  scope :pending, -> { where(submitted_at: nil) }

  # ---------------------------------------------------------------------------
  # Confirmation number — the submission's UUID primary key exposed to users.
  # ---------------------------------------------------------------------------
  def confirmation_number
    id.to_s
  end

  # ---------------------------------------------------------------------------
  # Status derived from the submitted_at timestamp.
  # ---------------------------------------------------------------------------
  def status
    submitted_at.present? ? 'submitted' : 'pending'
  end
end