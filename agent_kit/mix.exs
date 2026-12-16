defmodule AgentKit.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source "https://github.com/heals-dev/agents"

  # The parts of an agent that know nothing of heals: the Agent behaviour,
  # the model connection (any OpenAI-compatible server, local or hosted,
  # through req_llm; a scripted model for tests), and how outside text is
  # fenced as data. heal_agents builds heals' agents on it; other projects
  # (the heals UI library) can too.
  def project do
    [
      app: :agent_kit,
      version: @version,
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      test_coverage: [summary: [threshold: 95]],
      description: "Agents that read and suggest: behaviour, model connection, prompt fencing.",
      # On Hex as heals_agent_kit (agent_kit is someone else's); the app and
      # the modules keep their names: {:agent_kit, "~> 0.1", hex: :heals_agent_kit}.
      package: package(),
      source_url: @source,
      docs: [main: "readme", extras: ["README.md"], source_ref: "agent_kit-v#{@version}"]
    ]
  end

  defp package do
    [
      name: "heals_agent_kit",
      licenses: ["Apache-2.0"],
      links: %{"Source" => @source, "heals" => "https://heals.dev"},
      files: ~w(lib mix.exs README.md LICENSE NOTICE)
    ]
  end

  def application, do: [extra_applications: [:logger, :crypto]]

  defp deps do
    [
      {:req_llm, "~> 1.29"},
      {:jason, "~> 1.4"},
      # The fake model server in the tests.
      {:bandit, "~> 1.6", only: :test},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.38", only: :dev, runtime: false},
      {:mix_audit, "~> 2.1", only: [:dev, :test], runtime: false}
    ]
  end
end
