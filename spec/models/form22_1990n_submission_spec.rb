# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Form22_1990nSubmission, type: :model do
  subject(:submission) { build(:form22_1990n_submission) }

  # ── Validations ─────────────────────────────────────────────────────────────

  it { is_expected.to be_valid }
  it { is_expected.to validate_presence_of(:form_data) }
  it { is_expected.to validate_presence_of(:user_uuid) }

  describe 'with blank form_data' do
    subject { build(:form22_1990n_submission, form_data: '') }

    it { is_expected.not_to be_valid }

    it 'adds an error on form_data' do
      subject.valid?
      expect(subject.errors[:form_data]).not_to be_empty
    end
  end

  # ── Scopes ───────────────────────────────────────────────────────────────────

  describe '.pending' do
    let!(:pending_submission)   { create(:form22_1990n_submission, submitted_at: nil) }
    let!(:submitted_submission) { create(:form22_1990n_submission, submitted_at: Time.current) }

    it 'includes submissions without a submitted_at timestamp' do
      expect(described_class.pending).to include(pending_submission)
    end

    it 'excludes submissions that have been submitted' do
      expect(described_class.pending).not_to include(submitted_submission)
    end
  end

  # ── Instance methods ─────────────────────────────────────────────────────────

  describe '#confirmation_number' do
    let(:submission) { create(:form22_1990n_submission) }

    it 'is prefixed with 1990N-' do
      expect(submission.confirmation_number).to start_with('1990N-')
    end

    it 'incorporates the record id' do
      expect(submission.confirmation_number).to eq("1990N-#{submission.id}")
    end
  end

  describe '#submitted?' do
    it 'returns false when submitted_at is nil' do
      submission = build(:form22_1990n_submission, submitted_at: nil)
      expect(submission.submitted?).to be false
    end

    it 'returns true when submitted_at is set' do
      submission = build(:form22_1990n_submission, submitted_at: Time.current)
      expect(submission.submitted?).to be true
    end
  end

  # ── Encryption ───────────────────────────────────────────────────────────────

  describe 'encrypted form_data' do
    let(:payload) { '{"applicantInformation":{"veteranSocialSecurityNumber":"123456789"}}' }
    let(:record)  { create(:form22_1990n_submission, form_data: payload) }

    it 'persists the encrypted_form_data column' do
      expect(record.encrypted_form_data).to be_present
    end

    it 'stores a different value than the plaintext payload' do
      expect(record.encrypted_form_data).not_to eq(payload)
    end

    it 'decrypts back to the original form_data' do
      reloaded = described_class.find(record.id)
      expect(reloaded.form_data).to eq(payload)
    end
  end
end