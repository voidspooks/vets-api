# frozen_string_literal: true

class Form22_1990nSerializer < ActiveModel::Serializer
  type 'form22_1990n_submission'

  attributes :status, :confirmation_number, :submitted_at

  def status
    object.submitted? ? 'submitted' : 'pending'
  end

  def confirmation_number
    object.confirmation_number
  end

  def submitted_at
    object.submitted_at&.iso8601
  end
end