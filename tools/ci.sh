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

# agent_kit's Hex package carries the licence files: copies of the root's.
cmp -s LICENSE agent_kit/LICENSE && cmp -s NOTICE agent_kit/NOTICE \
  || { echo "agent_kit/LICENSE or NOTICE differs from the root's"; exit 1; }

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
    # On GitHub, failing tests also go out as annotations: the run's log
    # needs a signed-in reader, annotations don't (they are public).
    log="$(mktemp)"
    set +e
    mix test --warnings-as-errors --cover 2>&1 | tee "$log"
    status=${PIPESTATUS[0]}
    set -e
    if [ "$status" -ne 0 ]; then
      if [ "${GITHUB_ACTIONS:-}" = true ]; then
        grep -E -A20 '^ +[0-9]+\) test' "$log" | head -c 30000 \
          | awk 'BEGIN { ORS = "%0A" } { gsub(/%/, "%25"); gsub(/\r/, "%0D"); print }' \
          | sed 's/^/::error title=mix test failures in '"${p//\//-}"'::/'
        echo
      fi
      rm -f "$log"
      exit "$status"
    fi
    rm -f "$log"
  )
done
