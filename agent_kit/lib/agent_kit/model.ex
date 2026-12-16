defmodule AgentKit.Model do
  @moduledoc """
  The model connection for agents: one call, messages and tools in, text,
  tool calls and token usage out. `__MODULE__.OpenAI` talks to any
  OpenAI-compatible server, local (Ollama, vLLM, llama.cpp, LM Studio) or
  hosted, through req_llm.
  `__MODULE__.Scripted` replays recorded answers, for tests and evals.

  Messages are plain maps: `%{role: "system" | "user" | "assistant" |
  "tool", content: text}`, an assistant's with `tool_calls: [%{id, name,
  args}]`, a tool's with `tool_call_id`. Tools: `%{name, description,
  parameters}` (JSON Schema).
  """

  @type message :: %{
          required(:role) => String.t(),
          required(:content) => String.t(),
          optional(atom()) => term()
        }
  @type tool :: %{name: String.t(), description: String.t(), parameters: map()}
  @type call :: %{id: String.t(), name: String.t(), args: map()}
  @type reply :: %{
          text: String.t(),
          tool_calls: [call()],
          usage: %{input: non_neg_integer(), output: non_neg_integer()}
        }

  @callback chat([message()], [tool()], keyword()) :: {:ok, reply()} | {:error, term()}

  @doc """
  The cost of a reply's usage in US dollars, from `prices` (per million
  tokens, `%{model => {input, output}}`); 0 for a model without a price
  (a local one).
  """
  @spec cost(String.t(), map(), map()) :: float()
  def cost(model, %{input: i, output: o}, prices) do
    case Map.get(prices || %{}, model) do
      {pi, po} -> (i * pi + o * po) / 1_000_000
      _ -> 0.0
    end
  end
end
