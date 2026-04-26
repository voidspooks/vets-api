# frozen_string_literal: true

FactoryBot.define do
  factory :form22_1990n_submission, class: 'Form22_1990nSubmission' do
    user_uuid  { SecureRandom.uuid }
    form_data  do
      {
        'applicantInformation' => {
          'veteranSocialSecurityNumber' => '123456789',
          'gender'                      => 'M',
          'veteranDateOfBirth'          => '1990-01-01',
          'veteranFullName'             => {
            'first'  => 'John',
            'middle' => 'Q',
            'last'   => 'Doe'
          },
          'veteranAddress' => {
            'street'     => '123 Main St',
            'city'       => 'Springfield',
            'state'      => 'IL',
            'postalCode' => '62701',
            'country'    => 'USA'
          },
          'homePhone'  => '2175551234',
          'mobilePhone' => '2175554321',
          'email'      => 'john.doe@example.com'
        },
        'educationTraining' => {
          'typeOfEducation'          => ['collegeOrOtherSchool'],
          'schoolSelected'           => false,
          'highestRateAuthorization' => true
        },
        'serviceInformation' => {
          'activeDuty'    => false,
          'terminalLeave' => false,
          'servicePeriods' => [
            {
              'dateEnteredService' => '2010-06-01',
              'dateSeparated'      => '2014-05-31',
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
          'dateSigned'               => Date.current.iso8601
        }
      }.to_json
    end

    submitted_at { nil }

    trait :submitted do
      submitted_at { Time.current }
    end

    trait :with_direct_deposit do
      form_data do
        base = JSON.parse(__send__(:form_data))
        base['directDeposit'] = {
          'noDirectDeposit' => false,
          'bankAccount'     => {
            'accountType'   => 'checking',
            'routingNumber' => '021000021',
            'accountNumber' => '12345678'
          }
        }
        base.to_json
      end
    end
  end
end