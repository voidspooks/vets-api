# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Form22_1990nSubmission, type: :model do
  subject(:submission) { build(:form22_1990n_submission) }

  # ── validity ──────────────────────────────────────────────────────────────

  it 'is valid with factory defaults' do
    expect(submission).to be_valid
  end

  # ── validations ───────────────────────────────────────────────────────────

  it { is_expected.to validate_presence_of(:form_data) }

  it 'is invalid when form_data is blank' do
    submission.form_data = ''
    expect(submission).not_to be_valid
    expect(submission.errors[:form_data]).to include("can't be blank")
  end

  # ── scopes ────────────────────────────────────────────────────────────────

  describe '.pending' do
    it 'includes records with nil submitted_at' do
      record = create(:form22_1990n_submission, submitted_at: nil)
      expect(described_class.pending).to include(record)
    end

    it 'excludes records with a present submitted_at' do
      record = create(:form22_1990n_submission, submitted_at: Time.current)
      expect(described_class.pending).not_to include(record)
    end
  end

  # ── status ────────────────────────────────────────────────────────────────

  describe '#status' do
    it 'returns "pending" when submitted_at is nil' do
      submission.submitted_at = nil
      expect(submission.status).to eq('pending')
    end

    it 'returns "submitted" when submitted_at is set' do
      submission.submitted_at = Time.current
      expect(submission.status).to eq('submitted')
    end
  end

  # ── confirmation_number ───────────────────────────────────────────────────

  describe '#confirmation_number' do
    it 'returns the string representation of the record id' do
      record = create(:form22_1990n_submission)
      expect(record.confirmation_number).to eq(record.id.to_s)
    end
  end
end