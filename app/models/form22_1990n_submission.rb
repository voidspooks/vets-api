# frozen_string_literal: true

class Form22_1990nSubmission < ApplicationRecord
  self.table_name = 'form22_1990n_submissions'

  # KMS-encrypted storage of PII-bearing form payload.
  # attr_encrypted delegates actual encryption to the KMS client
  # wired up in config/initializers/attr_encrypted.rb.
  attr_encrypted :form_data,
                 key: Settings.db_encryption_key,
                 mode: :per_attribute_iv,
                 encode: true,
                 encode_iv: true,
                 attribute: 'encrypted_form_data',
                 iv_attribute: 'encrypted_form_data_iv'

  validates :form_data, presence: true
  validates :user_uuid, presence: true

  scope :pending, -> { where(submitted_at: nil) }

  # Returns a human-readable confirmation number surfaced to veterans
  # on the confirmation page. Prefixed with '1990N-' so support staff
  # can immediately identify the form type from the confirmation string.
  def confirmation_number
    "1990N-#{id}"
  end

  # Convenience predicate used by the Sidekiq job and monitoring.
  def submitted?
    submitted_at.present?
  end
end