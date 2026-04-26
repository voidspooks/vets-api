# frozen_string_literal: true

# This file is drawn from config/routes.rb via:
#   draw :form22_1990n
# which calls Rails.application.routes.draw { eval(IO.read(file)) }.
# Only the actions actually served are registered — no index/show/destroy.

namespace :v0 do
  post 'form22_1990n', to: 'form22_1990n#create'
end