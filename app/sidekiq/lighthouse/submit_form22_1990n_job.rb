# frozen_string_literal: true

require 'lighthouse/benefits_intake/service'

module Lighthouse
  class SubmitForm22_1990nJob
    include Sidekiq::Worker

    sidekiq_options retry: 5, queue: 'default'

    STATS_KEY_BASE   = 'edu.1990n.lighthouse'
    FORM_ID          = '22-1990N'

    def perform(submission_id)
      submission = Form22_1990nSubmission.find(submission_id)

      if submission.submitted?
        log_message_to_sentry(
          "Form22_1990nSubmission #{submission_id} already submitted; skipping.",
          :warn
        )
        return
      end

      StatsD.measure("#{STATS_KEY_BASE}.perform.duration") do
        upload_to_benefits_intake(submission)
      end
    rescue ActiveRecord::RecordNotFound => e
      StatsD.increment("#{STATS_KEY_BASE}.failure",
                       tags: ['error:record_not_found'])
      raise e
    rescue => e
      StatsD.increment("#{STATS_KEY_BASE}.failure",
                       tags: ["error:#{e.class}"])
      raise e
    end

    private

    def upload_to_benefits_intake(submission)
      service = BenefitsIntakeService::Service.new

      response = service.upload_form(
        form_path:     build_form_payload(submission),
        metadata_path: build_metadata_payload(submission),
        form_id:       FORM_ID
      )

      submission.update!(submitted_at: Time.current)

      StatsD.increment("#{STATS_KEY_BASE}.success")

      response
    end

    # Writes the raw form_data JSON to a Tempfile and returns its path.
    # BenefitsIntakeService expects a file path for multipart upload.
    def build_form_payload(submission)
      tmpfile = Tempfile.new(["form22_1990n_#{submission.id}", '.json'])
      tmpfile.write(submission.form_data)
      tmpfile.rewind
      tmpfile.path
    ensure
      tmpfile&.close
    end

    def build_metadata_payload(submission)
      metadata = {
        veteranFirstName:  extract_first_name(submission),
        veteranLastName:   extract_last_name(submission),
        fileNumber:        extract_ssn(submission),
        zipCode:           extract_zip(submission),
        source:            'VA.gov',
        docType:           FORM_ID,
        businessLine:      'EDU'
      }

      tmpfile = Tempfile.new(["form22_1990n_meta_#{submission.id}", '.json'])
      tmpfile.write(metadata.to_json)
      tmpfile.rewind
      tmpfile.path
    ensure
      tmpfile&.close
    end

    def parsed_form_data(submission)
      @parsed_form_data ||= JSON.parse(submission.form_data)
    end

    def extract_first_name(submission)
      parsed_form_data(submission).dig(
        'applicantInformation', 'veteranFullName', 'first'
      ).to_s
    end

    def extract_last_name(submission)
      parsed_form_data(submission).dig(
        'applicantInformation', 'veteranFullName', 'last'
      ).to_s
    end

    def extract_ssn(submission)
      parsed_form_data(submission).dig(
        'applicantInformation', 'veteranSocialSecurityNumber'
      ).to_s
    end

    def extract_zip(submission)
      parsed_form_data(submission).dig(
        'applicantInformation', 'veteranAddress', 'postalCode'
      ).to_s[0, 5]
    end
  end
end