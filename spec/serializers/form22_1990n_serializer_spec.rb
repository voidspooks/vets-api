# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Form22_1990nSerializer, type: :serializer do
  subject(:serialized) { described_class.new(submission).serializable_hash }

  let(:submission) do
    build(
      :form22_1990n_submission,
      submitted_at: Time.zone.parse('2024-01-15T14:32:00Z')
    )
  end

  it 'includes the :status attribute' do
    expect(serialized.dig(:data, :attributes)).to have_key(:status)
  end

  it 'includes the :confirmation_number attribute' do
    expect(serialized.dig(:data, :attributes)).to have_key(:confirmation_number)
  end

  it 'includes the :submitted_at attribute' do
    expect(serialized.dig(:data, :attributes)).to have_key(:submitted_at)
  end

  it 'sets the correct status value' do
    submission.submitted_at = nil
    expect(serialized.dig(:data, :attributes, :status)).to eq('pending')
  end

  it 'sets the correct submitted_at value' do
    expect(serialized.dig(:data, :attributes, :submitted_at))
      .to eq(Time.zone.parse('2024-01-15T14:32:00Z'))
  end

  it 'sets the type to form22_1990n_submission' do
    expect(serialized.dig(:data, :type)).to eq(:form22_1990n_submission)
  end
end