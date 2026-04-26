# frozen_string_literal: true

module V0
  class Form22_1990nController < ApplicationController
    before_action :authenticate
    before_action :require_loa3

    def create
      submission = Form22_1990nSubmission.new(
        form_data: form22_1990n_params[:form_data],
        user_uuid: current_user.uuid
      )

      unless submission.valid?
        render json: { errors: submission.errors.full_messages },
               status: :unprocessable_entity
        return
      end

      submission.save!

      StatsD.increment('edu.1990n.submission.attempt')
      Lighthouse::SubmitForm22_1990nJob.perform_async(submission.id)
      StatsD.increment('edu.1990n.submission.success')

      render json: Form22_1990nSerializer.new(submission).serializable_hash,
             status: :ok
    rescue => e
      StatsD.increment('edu.1990n.submission.failure', tags: ["error:#{e.class}"])
      raise
    end

    private

    def form22_1990n_params
      params.require(:form22_1990n).permit(:form_data)
    end

    def require_loa3
      unless current_user.loa3?
        render json: { errors: ['LOA3 is required to submit this form'] },
               status: :forbidden
        nil
      end
    end
  end
end