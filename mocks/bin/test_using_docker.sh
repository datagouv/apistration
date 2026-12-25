#!/usr/bin/env sh

# Define some constants
SCRIPT="$(readlink -f "$0")"
SCRIPT_NAME="$(basename "$SCRIPT")"
SCRIPT_PATH="$(realpath "$(dirname "$SCRIPT")")"
PROJECT_PATH="$(realpath "$SCRIPT_PATH/..")"
RUBY_VERSION="$(cat "$PROJECT_PATH/.ruby-version" | head -n1)"
TMP_FOLDER="/tmp/apistration_mocks_test_bundler_cache"
CONTAINER_NAME="apistration_mocks_test"

IMAGE="$CONTAINER_NAME:$RUBY_VERSION"

mkdir -p "$TMP_FOLDER" || exit 1

docker build -t "$IMAGE" - <<DOCKERFILE || exit 1
FROM ruby:$RUBY_VERSION
ENV RUSTUP_HOME=/usr/local/rustup
RUN apt-get update && apt-get install -y --no-install-recommends rustup libclang-dev && rustup default stable
DOCKERFILE

exec docker run \
  --rm \
  --name "$CONTAINER_NAME" \
  -u "$(id -u)" \
  -it \
  -v "$PROJECT_PATH:/app" \
  -v "$TMP_FOLDER:/tmp/gems" \
  "$IMAGE" \
  sh -c '\
    cd /app && \
    export BUNDLE_PATH=/tmp/gems && \
    export GEM_HOME=/tmp/gems && \
    export HOME="/tmp/gems" && \
    bundle config set --local path "/tmp/gems" && \
    bundle install && \
    bundle exec rspec \
    '" $*"

