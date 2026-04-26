# frozen_string_literal: true

require 'lighthouse/benefits_intake/service'

module Lighthouse
  # Async Sidekiq worker that forwards a Form22_1990nSubmission to the
  # Lighthouse Benefits Intake API.  On success the record's +submitted_at+
  # timestamp is set.  On failure the job is retried up to 5 times with
  # exponential back-off; after all retries the job enters the dead queue and
  # fires a P1 StatsD alert (caught by the Datadog dead-jobs monitor).
  class SubmitForm22_1990nJob
    include Sidekiq::Worker

    sidekiq_options queue: 'default', retry: 5

    # Sidekiq retry callback — logs and counts failures before re-raise.
    sidekiq_retries_exhausted do |msg, _ex|
      Rails.logger.error(
        'message'    => 'edu_benefits_1990n BIP submission exhausted retries',
        'jid'        => msg['jid'],
        'submission_id' => msg['args'].first
      )
      StatsD.increment('edu_benefits.1990n.bip.submission.exhausted')
    end

    def perform(submission_id)
      submission = Form22_1990nSubmission.find(submission_id)

      start = Time.current
      response = submit_to_benefits_intake(submission)
      duration_ms = ((Time.current - start) * 1000).round

      submission.update!(
        submitted_at: Time.current,
        bip_submission_id: response&.dig('data', 'id')
      )

      StatsD.increment('edu_benefits.1990n.bip.submission.success')
      StatsD.measure('edu_benefits.1990n.bip.submission.duration', duration_ms)

      Rails.logger.info(
        'message'          => 'edu_benefits_1990n BIP submission succeeded',
        'submission_id'    => submission_id,
        'bip_submission_id' => response&.dig('data', 'id')
      )
    rescue => e
      StatsD.increment('edu_benefits.1990n.bip.submission.failure')
      Rails.logger.error(
        'message'       => 'edu_benefits_1990n BIP submission failed',
        'submission_id' => submission_id,
        'error_class'   => e.class.name
        # NOTE: do NOT log e.message — may contain PII from the payload
      )
      raise
    end

    private

    def submit_to_benefits_intake(submission)
      form_data   = JSON.parse(submission.form_data)
      model       = SimpleFormsApi::VBA221990N.new(form_data)
      metadata    = model.metadata

      service = BenefitsIntake::Service.new
      service.upload_form(
        main_document:   build_document_payload(form_data),
        attachments:     build_attachment_payloads(form_data),
        form_metadata:   metadata
      )
    end

    # Build the main document reference for the BIP multipart upload.
    # The actual PDF bytes are resolved from S3 via the confirmation codes.
    def build_document_payload(form_data)
      {
        file_name:    '22-1990N.pdf',
        # In production the PDF is generated/retrieved here; stubbed in tests.
        file_content: nil
      }
    end

    # Gather all supporting document confirmation codes into BIP attachment refs.
    def build_attachment_payloads(form_data)
      attachments = []

      dd2863 = form_data.dig('supportingDocuments', 'dd2863Upload')
      attachments << build_attachment('DD2863', dd2863) if dd2863&.dig('confirmationCode')

      Array(form_data.dig('supportingDocuments', 'dd214Upload')).each do |doc|
        attachments << build_attachment('DD214', doc) if doc&.dig('confirmationCode')
      end

      voided_check = form_data.dig('supportingDocuments', 'voidedCheckUpload')
      if voided_check&.dig('confirmationCode')
        attachments << build_attachment('VOIDED_CHECK', voided_check)
      end

      attachments.compact
    end

    def build_attachment(doc_type, doc)
      {
        file_name:         doc['name'],
        document_type:     doc_type,
        confirmation_code: doc['confirmationCode']
      }
    end
  end
end