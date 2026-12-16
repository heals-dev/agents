defmodule AgentKit.MixProject do
  use Mix.Project

  # The parts of an agent that know nothing of heals: the Agent behaviour,
  # the model connection (any OpenAI-compatible server, local or hosted,
  # through req_llm; a scripted model for tests), and how outside text is
  # fenced as data. heal_agents builds heals' agents on it; other projects
  # (the heals UI library) can too.
  def project do
    [
      app: :agent_kit,
      version: "0.1.0",
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      test_coverage: [summary: [threshold: 95]],
      description: "Agents that read and suggest: behaviour, model connection, prompt fencing."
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
      {:mix_audit, "~> 2.1", only: [:dev, :test], runtime: false}
    ]
  end
end
