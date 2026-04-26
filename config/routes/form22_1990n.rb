# frozen_string_literal: true

# Route fragment for VA Form 22-1990n (NCS Education Benefits).
# This file is drawn from config/routes.rb via:
#   draw :form22_1990n
# inside the `namespace :v0` block.

namespace :v0 do
  post 'form22_1990n', to: 'form22_1990n#create'
end