# heals agents

heals' Phase 3 agents, apart from the healer so the default healer image
carries none of their dependencies
([docs/25](https://github.com/heals-dev/docs/blob/main/25-agents.md)). Agents
read and suggest; they never act. Everything they propose goes through the
healer's policy gate and waits for a person.

| Project | What it is |
|---|---|
| `agent_kit` | The parts of an agent that know nothing of heals: the `AgentKit.Agent` behaviour, the model connection (`AgentKit.Model.OpenAI`: any OpenAI-compatible server, local or hosted, through req_llm; `AgentKit.Model.Scripted` for tests), and how outside text is fenced as data (`AgentKit.Prompt`) |
| `heal_agents` | heals' agents on it: read-only tools (Jido actions), the Diagnostician and the Planner, the Runner (shadow and propose modes, off by default), the eval suite and the Legion trial (dev and test only) |

`agent_kit` is on Hex as `heals_agent_kit`: `{:agent_kit, "~> 0.1", hex:
:heals_agent_kit}`. A tag `agent_kit-vX.Y.Z` publishes it through
`.github/workflows/release-agent-kit.yml`: built, signed keyless and
verified, published, and checked against what Hex serves
([agent_kit/README.md](agent_kit/README.md)).

## The healer

`heal_agents` depends on the healer from
[heals-dev/app](https://github.com/heals-dev/app) at the commit
`heal_agents/mix.exs` pins (`@app_ref`) and `mix.lock` locks, and uses its
config. To work against an app checkout instead:

    HEALS_APP_PATH=/path/to/app mix test

(`mix deps.get` then drops the healer from `mix.lock`: don't commit that.)
To move to a new app commit, change `@app_ref` and run `mix deps.get`.

## Image

`Dockerfile` builds `heals-healer-agents`: the healer at that commit with the
agents added, otherwise the same as heals-dev/app's `heals-healer` (release,
entrypoint, heals CLI, ports, runtime config). Tags (`v0.1.7`, after the app
release the lock points at) publish it through
`.github/workflows/release-images.yml`: pushed by digest, signed keyless,
SBOM and provenance attested, verified, and only then tagged.

    cosign verify docker.io/milsiz/heals-healer-agents:<tag> \
      --certificate-identity https://github.com/heals-dev/agents/.github/workflows/release-images.yml@refs/tags/<tag> \
      --certificate-oidc-issuer https://token.actions.githubusercontent.com

## Checks

    tools/ci-container.sh [agent_kit] [heal_agents]

runs what CI runs, in the Elixir image heals-dev/app pins. `heal_agents`'
tests need the healer's Postgres (see heals-dev/app's `tools/dev`).

Real-model evals are opt-in, in `heal_agents`:

    HEALS_EVAL_MODEL=qwen2.5:7b mix test test/evals --only eval

## Licence

Apache-2.0. Copyright 2026 milsiz LLC.
