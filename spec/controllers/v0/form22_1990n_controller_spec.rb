# frozen_string_literal: true

require 'rails_helper'

RSpec.describe V0::Form22_1990nController, type: :controller do
  let(:valid_form_data) do
    {
      personalInformation: {
        applicantFirstName: 'Jane',
        applicantLastName:  'Smith',
        applicantSSN:       '123456789',
        applicantSex:       'F',
        applicantDOB:       '1990-01-15'
      },
      contactInformation: {
        mailingAddress: {
          street:     '123 Main St',
          city:       'Springfield',
          state:      'VA',
          postalCode: '22150'
        }
      },
      certification: {
        certificationChecked: true
      }
    }
  end

  describe '#create' do
    context 'when authenticated as an LOA3 user' do
      let(:loa3_user) { create(:user, :loa3) }

      before do
        sign_in_as_user(loa3_user)
        allow(Flipper).to receive(:enabled?)
          .with(:edu_benefits_1990n_enabled, anything)
          .and_return(true)
        allow(Lighthouse::SubmitForm22_1990nJob).to receive(:perform_async)
      end

      it 'returns 200 with valid params' do
        post :create, params: { form22_1990n: { form_data: valid_form_data } }
        expect(response).to have_http_status(:ok)
      end

      it 'includes status in the response body' do
        post :create, params: { form22_1990n: { form_data: valid_form_data } }
        body = JSON.parse(response.body)
        expect(body).to have_key('data')
      end

      it 'enqueues the Lighthouse submission job' do
        expect(Lighthouse::SubmitForm22_1990nJob).to receive(:perform_async)
        post :create, params: { form22_1990n: { form_data: valid_form_data } }
      end

      it 'increments the StatsD success counter' do
        expect(StatsD).to receive(:increment).with('edu_benefits.1990n.submissions.total')
        expect(StatsD).to receive(:increment).with('edu_benefits.1990n.submissions.success')
        post :create, params: { form22_1990n: { form_data: valid_form_data } }
      end

      it 'returns 422 when form_data is missing' do
        allow_any_instance_of(Form22_1990nSubmission).to receive(:save).and_return(false)
        allow_any_instance_of(Form22_1990nSubmission)
          .to receive_message_chain(:errors, :full_messages)
          .and_return(['Form data can\'t be blank'])
        post :create, params: { form22_1990n: { form_data: nil } }
        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'returns 422 and increments validation_error counter on save failure' do
        allow_any_instance_of(Form22_1990nSubmission).to receive(:save).and_return(false)
        allow_any_instance_of(Form22_1990nSubmission)
          .to receive_message_chain(:errors, :full_messages)
          .and_return(['Form data can\'t be blank'])
        expect(StatsD).to receive(:increment).with('edu_benefits.1990n.submissions.validation_error')
        post :create, params: { form22_1990n: { form_data: nil } }
      end

      context 'when feature flag is disabled' do
        before do
          allow(Flipper).to receive(:enabled?)
            .with(:edu_benefits_1990n_enabled, anything)
            .and_return(false)
        end

        it 'returns 404' do
          post :create, params: { form22_1990n: { form_data: valid_form_data } }
          expect(response).to have_http_status(:not_found)
        end
      end
    end

    context 'when authenticated as an LOA1 user' do
      let(:loa1_user) { create(:user, :loa1) }

      before { sign_in_as_user(loa1_user) }

      it 'returns 403 Forbidden' do
        post :create, params: { form22_1990n: { form_data: valid_form_data } }
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'when unauthenticated' do
      it 'returns 401 Unauthorized' do
        post :create, params: { form22_1990n: { form_data: valid_form_data } }
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end