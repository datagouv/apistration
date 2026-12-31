# Be sure to restart your server when you modify this file.

# Version of your assets, change this if you want to expire all your assets.
Rails.application.config.assets.version = '1.0'

# Add additional assets to the asset load path.
# Rails.application.config.assets.paths << Emoji.images_path

# Precompile additional assets.
# application.js, application.css, and all non-JS/CSS in the app/assets
# folder are already added.

Rails.application.config.assets.precompile += %w(
  api_entreprise.css
  api_entreprise.js

  api_particulier.css
  api_particulier.js

  admin.css
  admin.js

  stimulus_application.js
  matomo.js
  redoc_init.js
)
