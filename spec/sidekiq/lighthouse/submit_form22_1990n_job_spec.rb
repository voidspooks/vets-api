# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Lighthouse::SubmitForm22_1990nJob, type: :job do
  include Sidekiq::Testing

  Sidekiq::Testing.fake!

  let(:form_data_json) do
    {
      'applicantInformation' => {
        'veteranSocialSecurityNumber' => '123456789',
        'gender'                      => 'M',
        'veteranDateOfBirth'          => '1990-01-01',
        'veteranFullName'             => { 'first' => 'John', 'last' => 'Doe' },
        'veteranAddress'              => {
          'street'     => '123 Main St',
          'city'       => 'Springfield',
          'state'      => 'IL',
          'postalCode' => '62701',
          'country'    => 'USA'
        }
      }
    }.to_json
  end

  let(:submission) { create(:form22_1990n_submission, form_data: form_data_json) }

  # ── Enqueueing ──────────────────────────────────────────────────────────────

  describe '.perform_async' do
    it 'enqueues exactly one job' do
      expect do
        described_class.perform_async(submission.id)
      end.to change(described_class.jobs, :size).by(1)
    end

    it 'sets the correct argument on the enqueued job' do
      described_class.perform_async(submission.id)
      job_args = described_class.jobs.last['args']
      expect(job_args).to eq([submission.id])
    end
  end

  # ── Execution ───────────────────────────────────────────────────────────────

  describe '#perform' do
    let(:intake_endpoint) do
      %r{https://.*benefits[-_]intake.*va\.gov.*/uploads}
    end

    before do
      stub_request(:post, intake_endpoint)
        .to_return(
          status:  200,
          body:    { data: { id: 'abc-123', type: 'document_upload' } }.to_json,
          headers: { 'Content-Type' => 'application/json' }
        )

      # Stub the BenefitsIntakeService to avoid real HTTP calls and file I/O.
      allow_any_instance_of(BenefitsIntakeService::Service)
        .to receive(:upload_form)
        .and_return({ status: 200 })
    end

    it 'completes without raising an error' do
      expect { described_class.new.perform(submission.id) }.not_to raise_error
    end

    it 'marks the submission as submitted' do
      described_class.new.perform(submission.id)
      expect(submission.reload.submitted_at).not_to be_nil
    end

    it 'increments the success StatsD counter' do
      expect(StatsD)
        .to receive(:increment)
        .with('edu.1990n.lighthouse.success')
      described_class.new.perform(submission.id)
    end

    context 'when the submission is already submitted' do
      let(:submission) do
        create(:form22_1990n_submission,
               form_data:    form_data_json,
               submitted_at: Time.current)
      end

      it 'skips the upload and does not raise' do
        expect_any_instance_of(BenefitsIntakeService::Service)
          .not_to receive(:upload_form)
        expect { described_class.new.perform(submission.id) }.not_to raise_error
      end
    end

    context 'when the submission record does not exist' do
      it 'raises ActiveRecord::RecordNotFound' do
        expect do
          described_class.new.perform(0)
        end.to raise_error(ActiveRecord::RecordNotFound)
      end

      it 'increments the failure StatsD counter' do
        expect(StatsD)
          .to receive(:increment)
          .with('edu.1990n.lighthouse.failure', tags: ['error:record_not_found'])
        begin
          described_class.new.perform(0)
        rescue ActiveRecord::RecordNotFound
          nil
        end
      end
    end

    context 'when the Lighthouse API returns an error' do
      before do
        allow_any_instance_of(BenefitsIntakeService::Service)
          .to receive(:upload_form)
          .and_raise(StandardError, 'Lighthouse unavailable')
      end

      it 'raises the error so Sidekiq can retry' do
        expect do
          described_class.new.perform(submission.id)
        end.to raise_error(StandardError, 'Lighthouse unavailable')
      end

      it 'increments the failure StatsD counter' do
        expect(StatsD)
          .to receive(:increment)
          .with('edu.1990n.lighthouse.failure', tags: ['error:StandardError'])
        begin
          described_class.new.perform(submission.id)
        rescue StandardError
          nil
        end
      end
    end
  end

  # ── Sidekiq configuration ───────────────────────────────────────────────────

  describe 'sidekiq_options' do
    it 'retries up to 5 times' do
      expect(described_class.sidekiq_options['retry']).to eq(5)
    end

    it 'is assigned to the default queue' do
      expect(described_class.sidekiq_options['queue']).to eq('default')
    end
  end
end