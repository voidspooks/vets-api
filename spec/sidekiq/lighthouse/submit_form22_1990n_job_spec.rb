# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Lighthouse::SubmitForm22_1990nJob, type: :job do
  include Sidekiq::Testing
  Sidekiq::Testing.fake!

  let(:form_data_hash) do
    {
      'personalInformation' => {
        'applicantFirstName' => 'Jane',
        'applicantLastName'  => 'Smith',
        'applicantSSN'       => '123456789',
        'applicantSex'       => 'F',
        'applicantDOB'       => '1990-01-15'
      },
      'contactInformation' => {
        'mailingAddress' => {
          'street'     => '123 Main St',
          'city'       => 'Springfield',
          'state'      => 'VA',
          'postalCode' => '22150'
        },
        'email' => 'jane.smith@example.com'
      },
      'supportingDocuments' => {
        'dd2863Upload' => {
          'name'             => 'dd2863.pdf',
          'confirmationCode' => '550e8400-e29b-41d4-a716-446655440000'
        },
        'dd214Upload'  => []
      }
    }
  end

  let(:submission) do
    create(:form22_1990n_submission, form_data: form_data_hash.to_json)
  end

  # ── enqueuing ─────────────────────────────────────────────────────────────

  describe '.perform_async' do
    it 'enqueues exactly one job' do
      expect {
        described_class.perform_async(submission.id)
      }.to change(described_class.jobs, :size).by(1)
    end

    it 'stores the submission id as the first argument' do
      described_class.perform_async(submission.id)
      job = described_class.jobs.last
      expect(job['args'].first).to eq(submission.id)
    end
  end

  # ── perform ───────────────────────────────────────────────────────────────

  describe '#perform' do
    let(:bip_response) do
      { 'data' => { 'id' => 'bip-uuid-1234', 'type' => 'document_upload' } }
    end

    before do
      stub_request(:post, /benefits-intake.lighthouse.va.gov/)
        .to_return(
          status: 200,
          body:   bip_response.to_json,
          headers: { 'Content-Type' => 'application/json' }
        )

      # Stub the BenefitsIntake service to avoid real HTTP calls.
      allow_any_instance_of(BenefitsIntake::Service)
        .to receive(:upload_form)
        .and_return(bip_response)
    end

    it 'performs without raising an error' do
      expect { described_class.new.perform(submission.id) }.not_to raise_error
    end

    it 'sets submitted_at on the submission record' do
      described_class.new.perform(submission.id)
      expect(submission.reload.submitted_at).not_to be_nil
    end

    it 'increments the StatsD success counter' do
      expect(StatsD).to receive(:increment)
        .with('edu_benefits.1990n.bip.submission.success')
      described_class.new.perform(submission.id)
    end

    it 'measures the StatsD duration' do
      expect(StatsD).to receive(:measure)
        .with('edu_benefits.1990n.bip.submission.duration', anything)
      described_class.new.perform(submission.id)
    end

    context 'when the BIP service raises an error' do
      before do
        allow_any_instance_of(BenefitsIntake::Service)
          .to receive(:upload_form)
          .and_raise(StandardError, 'BIP unavailable')
      end

      it 're-raises the error so Sidekiq can retry' do
        expect {
          described_class.new.perform(submission.id)
        }.to raise_error(StandardError)
      end

      it 'increments the StatsD failure counter before re-raising' do
        expect(StatsD).to receive(:increment)
          .with('edu_benefits.1990n.bip.submission.failure')
        expect {
          described_class.new.perform(submission.id)
        }.to raise_error(StandardError)
      end
    end

    context 'when the submission record does not exist' do
      it 'raises ActiveRecord::RecordNotFound' do
        expect {
          described_class.new.perform(0)
        }.to raise_error(ActiveRecord::RecordNotFound)
      end
    end
  end
end