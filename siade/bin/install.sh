#!/bin/bash

which brew &> /dev/null && brew ls --versions gpgme &> /dev/null || brew install gpgme
which apt-get &> /dev/null && apt-get install libgpgme11-dev
which pacman &> /dev/null && pacman -S gnupg gpgme
./bin/import_gpg_keys.sh

psql -f ./db/postgresql_setup.txt
bundle install
bin/rails db:schema:load RAILS_ENV=test
