#!/usr/bin/env bash
# Runs tools/ci.sh inside the Elixir image heals-dev/app pins (OTP 28.5.0.10,
# OpenSSL 3.5: the healer needs ML-KEM and ML-DSA), the way CI does:
#
#   tools/ci-container.sh [projects]
#
# heal_agents' tests need the healer's Postgres on localhost: CI shares the
# runner's network (HEALS_CI_NETWORK, default host); HEALS_DB_PORT as in app.
set -euo pipefail
cd "$(dirname "$0")/.."

image="public.ecr.aws/docker/library/elixir@sha256:f24f6348953c1e7d2df22cf33c8290f1471c759fa081d2f8f7d21e7556d8e396"

exec docker run --rm \
  --network "${HEALS_CI_NETWORK:-host}" \
  -e MIX_ENV=test -e HEALS_DB_PORT="${HEALS_DB_PORT:-5433}" -e GITHUB_ACTIONS \
  -e MIX_HOME=/work/.ci/mix -e HEX_HOME=/work/.ci/hex \
  -v "$PWD:/work" -w /work \
  "$image" \
  bash -c 'mix local.hex --force --if-missing >/dev/null && mix local.rebar --force --if-missing >/dev/null && tools/ci.sh "$@"' ci "$@"
