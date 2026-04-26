# frozen_string_literal: true

module V0
  class Form22_1990nController < ApplicationController
    include ActionController::MimeResponds

    before_action :authenticate
    before_action :verify_loa3
    before_action :check_feature_flag

    # POST /v0/form22_1990n
    def create
      submission = Form22_1990nSubmission.new(
        form_data:    permitted_params[:form_data].to_json,
        user_uuid:    current_user.uuid
      )

      unless submission.save
        StatsD.increment('edu_benefits.1990n.submissions.validation_error')
        return render json: { errors: submission.errors.full_messages },
                      status: :unprocessable_entity
      end

      StatsD.increment('edu_benefits.1990n.submissions.total')
      StatsD.increment('edu_benefits.1990n.submissions.success')

      Lighthouse::SubmitForm22_1990nJob.perform_async(submission.id)

      render json: Form22_1990nSerializer.new(submission).serializable_hash,
             status: :ok
    rescue StandardError => e
      StatsD.increment('edu_benefits.1990n.submissions.failure')
      raise e
    end

    private

    def permitted_params
      params.require(:form22_1990n).permit!
    end

    def check_feature_flag
      unless Flipper.enabled?(:edu_benefits_1990n_enabled, current_user)
        render json: { errors: [{ title: 'Not Found', status: '404' }] },
               status: :not_found
      end
    end

    def verify_loa3
      unless current_user&.loa3?
        render json: { errors: [{ title: 'Forbidden', status: '403',
                                  detail: 'Identity verification required (LOA3).' }] },
               status: :forbidden
      end
    end
  end
end