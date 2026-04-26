# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Form22_1990nSerializer, type: :serializer do
  let(:submission) do
    create(
      :form22_1990n_submission,
      submitted_at: Time.zone.parse('2026-04-26T14:00:00Z')
    )
  end

  subject(:serialized) { described_class.new(submission).serializable_hash }

  it 'produces a hash' do
    expect(serialized).to be_a(Hash)
  end

  describe 'attributes' do
    let(:attributes) { serialized.dig(:data, :attributes) }

    it 'includes the status key' do
      expect(attributes).to have_key(:status)
    end

    it 'includes the confirmation_number key' do
      expect(attributes).to have_key(:confirmation_number)
    end

    it 'includes the submitted_at key' do
      expect(attributes).to have_key(:submitted_at)
    end
  end

  describe 'status attribute' do
    context 'when the submission has been submitted' do
      it 'returns "submitted"' do
        expect(serialized.dig(:data, :attributes, :status)).to eq('submitted')
      end
    end

    context 'when the submission is still pending' do
      let(:submission) { create(:form22_1990n_submission, submitted_at: nil) }

      it 'returns "pending"' do
        expect(serialized.dig(:data, :attributes, :status)).to eq('pending')
      end
    end
  end

  describe 'confirmation_number attribute' do
    it 'matches the 1990N-<id> format' do
      expect(serialized.dig(:data, :attributes, :confirmation_number))
        .to match(/^1990N-\d+$/)
    end
  end

  describe 'submitted_at attribute' do
    it 'is formatted as an ISO 8601 string' do
      expect(serialized.dig(:data, :attributes, :submitted_at))
        .to eq('2026-04-26T14:00:00Z')
    end

    context 'when submitted_at is nil' do
      let(:submission) { create(:form22_1990n_submission, submitted_at: nil) }

      it 'returns nil' do
        expect(serialized.dig(:data, :attributes, :submitted_at)).to be_nil
      end
    end
  end

  describe 'type' do
    it 'is form22_1990n_submission' do
      expect(serialized.dig(:data, :type)).to eq(:form22_1990n_submission)
    end
  end
end