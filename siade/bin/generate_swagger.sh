#!/bin/bash

failed_steps=()

ADDITIONAL_RSPEC_OPTS="--tag response" SWAGGER_DRY_RUN=0 RAILS_ENV=test bundle exec rails rswag PATTERN="spec/requests/api_*/**/*_spec.rb" ||
  failed_steps+=("rswag")
bundle exec rails runner bin/augment_openapi_files.rb ||
  failed_steps+=("augment_openapi_files")
bundle exec rails runner bin/generate_errors_nomenclature.rb ||
  failed_steps+=("generate_errors_nomenclature")

if [ ${#failed_steps[@]} -ne 0 ]; then
  echo "Swagger generation failed (${failed_steps[*]}): do not commit the generated files" >&2
  exit 1
fi
