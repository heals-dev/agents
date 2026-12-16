defmodule HealAgents.Model do
  @moduledoc """
  The model heals' agents use (`AgentKit.Model`): the one configured in
  `config :healer, :agents, model: [...]` (`Healer.Agents.model/0`), by
  default through `AgentKit.Model.OpenAI`.
  """

  @doc "The configured model: `{module, opts}`."
  @spec configured() :: {module(), keyword()}
  def configured do
    {mod, opts} = Healer.Agents.model()
    {mod || AgentKit.Model.OpenAI, opts}
  end

  @doc "The name a run records for a model (`Healer.Agents.model_label/1`)."
  @spec label({module(), keyword()}) :: String.t()
  defdelegate label(model), to: Healer.Agents, as: :model_label

  @doc "The cost of a reply's usage (`AgentKit.Model.cost/3`)."
  @spec cost(String.t(), map(), map()) :: float()
  defdelegate cost(model, usage, prices), to: AgentKit.Model
end
