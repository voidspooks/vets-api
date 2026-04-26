# frozen_string_literal: true

FactoryBot.define do
  factory :form22_1990n_submission, class: 'Form22_1990nSubmission' do
    form_data do
      {
        personalInformation: {
          applicantFirstName:    'Jane',
          applicantMiddleInitial: 'A',
          applicantLastName:     'Smith',
          applicantSSN:          '123456789',
          applicantSex:          'F',
          applicantDOB:          '1990-01-15'
        },
        contactInformation: {
          mailingAddress: {
            street:     '123 Main St',
            city:       'Springfield',
            state:      'VA',
            postalCode: '22150'
          },
          homePhone: '5551234567',
          email:     'jane.smith@example.com'
        },
        trainingProgram: {
          trainingType: { collegeOrSchool: true }
        },
        serviceInformation: {
          isActiveDuty:      false,
          isOnTerminalLeave: false,
          servicePeriods: [
            {
              dateEnteredService: '2003-10-15',
              dateSeparated:      '2005-01-20',
              serviceComponent:   'USA',
              serviceStatus:      'Active duty'
            }
          ]
        },
        additionalAssistance: { isSeniorROTCScholar: false },
        supportingDocuments: {
          dd2863Upload: {
            name:             'dd2863.pdf',
            confirmationCode: '550e8400-e29b-41d4-a716-446655440000'
          },
          dd214Upload: []
        },
        certification: { certificationChecked: true }
      }.to_json
    end

    user_uuid    { SecureRandom.uuid }
    submitted_at { nil }
  end
end