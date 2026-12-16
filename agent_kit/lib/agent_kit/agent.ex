defmodule AgentKit.Agent do
  @moduledoc """
  An agent: something that reads and suggests. The runtime behind one (Jido,
  Legion, a kagent adapter, plain code) is its own business; its caller only
  calls `run/2`, so one agent can take another's place.

  `role/0` is what it is for, in its caller's words (heals: `:diagnose` or
  `:plan`; the heals UI library: `:change`). `run/2` gets its input and a
  context (the model `{module, opts}`, limits), and returns its output and what it used: `%{input, output}`
  tokens, `tool_calls`, and the calls it made (`calls`: id, tool, ok?).
  Agents never act: what they return is a suggestion, for the caller's own
  checks (in heals: the policy gate and a person).
  """

  @type usage :: %{
          input: non_neg_integer(),
          output: non_neg_integer(),
          tool_calls: non_neg_integer()
        }
  @type result :: {:ok, map(), usage()} | {:error, term(), usage()}

  @callback name() :: String.t()
  @callback role() :: atom()
  @callback run(input :: map(), context :: map()) :: result()

  @doc "No usage yet."
  @spec zero() :: usage()
  def zero, do: %{input: 0, output: 0, tool_calls: 0}

  @doc "Adds a model reply's usage."
  @spec add(usage(), map()) :: usage()
  def add(u, %{input: i, output: o}), do: %{u | input: u.input + i, output: u.output + o}
end
