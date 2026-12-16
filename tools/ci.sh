#!/usr/bin/env bash
# Runs the same checks as CI for each Mix project here, or for the projects
# given as arguments: tools/ci.sh agent_kit
#
# heal_agents builds against heals-dev/app at the ref its mix.exs pins, or
# against an app checkout with HEALS_APP_PATH (absolute, or from heal_agents/).
set -euo pipefail
cd "$(dirname "$0")/.."

projects=("$@")
[ ${#projects[@]} -eq 0 ] && projects=(agent_kit heal_agents)

for p in "${projects[@]}"; do
  echo "==> $p"
  (
    cd "$p"
    mix deps.get --check-locked
    mix hex.audit
    mix deps.audit
    mix format --check-formatted
    mix compile --warnings-as-errors --force
    mix credo --strict
    mix test --warnings-as-errors --cover
  )
done
