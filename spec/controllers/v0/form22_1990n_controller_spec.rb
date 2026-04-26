# frozen_string_literal: true

require 'rails_helper'

RSpec.describe V0::Form22_1990nController, type: :controller do
  let(:loa3_user) { build(:user, :loa3) }
  let(:loa1_user) { build(:user, :loa1) }

  let(:valid_form_data) do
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
      },
      'educationTraining' => {
        'typeOfEducation'        => ['collegeOrOtherSchool'],
        'schoolSelected'         => false,
        'highestRateAuthorization' => true
      },
      'serviceInformation' => {
        'activeDuty'     => false,
        'terminalLeave'  => false,
        'servicePeriods' => [
          {
            'dateEnteredService' => '2010-06-01',
            'serviceComponent'   => 'USMC',
            'serviceStatus'      => 'Active duty'
          }
        ]
      },
      'concurrentBenefits' => {
        'seniorRotcScholarship' => false
      },
      'certification' => {
        'privacyAgreementAccepted' => true,
        'dateSigned'               => '2026-04-26'
      }
    }.to_json
  end

  describe '#create' do
    context 'when the user is not authenticated' do
      it 'returns 401 Unauthorized' do
        post :create, params: { form22_1990n: { form_data: valid_form_data } }
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when the user is authenticated as LOA1 (identity not verified)' do
      before { sign_in_as_user(loa1_user) }

      it 'returns 403 Forbidden' do
        post :create, params: { form22_1990n: { form_data: valid_form_data } }
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'when authenticated as an LOA3 user' do
      before do
        sign_in_as_user(loa3_user)
        allow(Lighthouse::SubmitForm22_1990nJob)
          .to receive(:perform_async)
          .and_return(true)
      end

      context 'with valid params' do
        it 'returns HTTP 200' do
          post :create, params: { form22_1990n: { form_data: valid_form_data } }
          expect(response).to have_http_status(:ok)
        end

        it 'includes status in the response body' do
          post :create, params: { form22_1990n: { form_data: valid_form_data } }
          json = JSON.parse(response.body)
          expect(json.dig('data', 'attributes', 'status')).to eq('pending')
        end

        it 'includes a confirmation_number in the response body' do
          post :create, params: { form22_1990n: { form_data: valid_form_data } }
          json = JSON.parse(response.body)
          expect(json.dig('data', 'attributes', 'confirmation_number')).to match(/^1990N-\d+$/)
        end

        it 'enqueues a Lighthouse submission job' do
          expect(Lighthouse::SubmitForm22_1990nJob)
            .to receive(:perform_async)
            .once
          post :create, params: { form22_1990n: { form_data: valid_form_data } }
        end

        it 'persists a Form22_1990nSubmission record' do
          expect do
            post :create, params: { form22_1990n: { form_data: valid_form_data } }
          end.to change(Form22_1990nSubmission, :count).by(1)
        end

        it 'increments the submission attempt StatsD counter' do
          expect(StatsD).to receive(:increment).with('edu.1990n.submission.attempt')
          expect(StatsD).to receive(:increment).with('edu.1990n.submission.success')
          post :create, params: { form22_1990n: { form_data: valid_form_data } }
        end
      end

      context 'with missing form_data param' do
        it 'returns HTTP 422' do
          post :create, params: {}
          expect(response).to have_http_status(:unprocessable_entity)
        end

        it 'returns a descriptive error body' do
          post :create, params: {}
          json = JSON.parse(response.body)
          expect(json).to have_key('errors')
        end
      end

      context 'with blank form_data' do
        it 'returns HTTP 422 due to model validation' do
          post :create, params: { form22_1990n: { form_data: '' } }
          expect(response).to have_http_status(:unprocessable_entity)
        end
      end
    end
  end
end