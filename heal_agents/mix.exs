defmodule HealAgents.MixProject do
  use Mix.Project

  # heals' Phase 3 agents (docs/25-agents.md), in their own repository so
  # the default healer carries none of their dependencies: only the
  # heals-healer-agents image (Dockerfile at the repository root) is built
  # from here. The healer is a dependency (heals-dev/app at @app_ref, or a
  # checkout: HEALS_APP_PATH, absolute or from heal_agents/), built in the same
  # environment (its test support too, in test), and its config is the
  # config: one `config :healer, :agents`, one runtime.exs.

  # The heals-dev/app commit the agents are built and released against.
  @app_ref "4b09a29bbabec4eb2fc4dd01624d6fe2ddf3b136"
  def project do
    [
      app: :heal_agents,
      version: "0.1.0",
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      elixirc_paths: elixirc_paths(Mix.env()),
      deps: deps(),
      aliases: aliases(),
      releases: releases(),
      test_coverage: [
        summary: [threshold: 95],
        ignore_modules: [
          # Test support: the eval harness and its fake probe.
          ~r/^HealAgents\.Evals/,
          # The Legion trial (dev and test only, not in the release): it runs
          # only against a real model, in the opt-in evals (test/evals).
          ~r/^HealAgents\.Legion/
        ]
      ],
      description: "The heals agents: diagnose and propose, never act."
    ]
  end

  def application do
    [extra_applications: [:logger], mod: {HealAgents.Application, []}]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp deps do
    [
      healer(),
      {:agent_kit, path: "../agent_kit"},
      # Read-only tools as Jido actions, models through jido_ai's req_llm.
      {:jido_action, "~> 2.4"},
      {:jido_ai, "~> 2.4"},
      # The Legion trial (A4): a Diagnostician that writes sandboxed scripts
      # against read-only bindings. Not in the release until it wins.
      {:legion, "~> 0.7.0", only: [:dev, :test]},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:mix_audit, "~> 2.1", only: [:dev, :test], runtime: false}
    ]
  end

  # The app checkout the healer comes from: HEALS_APP_PATH, else the one Mix
  # fetched into deps/.
  defp app_root do
    case System.get_env("HEALS_APP_PATH") do
      nil -> Path.expand("deps/healer", __DIR__)
      p -> Path.expand(p, __DIR__)
    end
  end

  defp healer do
    case System.get_env("HEALS_APP_PATH") do
      nil ->
        {:healer,
         git: "https://github.com/heals-dev/app.git",
         ref: @app_ref,
         subdir: "apps/healer",
         env: Mix.env()}

      p ->
        {:healer, path: Path.join(Path.expand(p, __DIR__), "apps/healer"), env: Mix.env()}
    end
  end

  # `MIX_ENV=prod mix release healer` here: the healer's release, with the
  # agents in it. Same name, entrypoint, runtime config and release steps
  # as heals-dev/app's apps/healer (rel/release_steps.exs, loaded once the
  # healer is fetched).
  defp releases do
    [
      healer: [
        include_executables_for: [:unix],
        applications: [healer: :permanent, heal_agents: :permanent, inets: :load],
        strip_beams: true,
        runtime_config_path: Path.join(app_root(), "apps/healer/config/runtime.exs"),
        rel_templates_path: Path.join(app_root(), "apps/healer/rel"),
        steps: [
          :assemble,
          &release_step(&1, :otp_version),
          &release_step(&1, :no_cookie_argument)
        ]
      ]
    ]
  end

  defp release_step(release, step) do
    Code.require_file(Path.join(app_root(), "apps/healer/rel/release_steps.exs"))
    apply(Healer.ReleaseSteps, step, [release])
  end

  defp aliases do
    [
      # The repo is the healer's: name it, or Ecto finds none in this app.
      test: ["ecto.create --quiet -r Healer.Repo", "ecto.migrate --quiet -r Healer.Repo", "test"]
    ]
  end
end
