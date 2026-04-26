# frozen_string_literal: true

# JSONAPI-compliant serializer for Form22_1990nSubmission records.
# Follows the ActiveModel::Serializer convention used across vets-api.
class Form22_1990nSerializer
  include JSONAPI::Serializer

  set_type :form22_1990n_submission

  attributes :status, :confirmation_number, :submitted_at
end