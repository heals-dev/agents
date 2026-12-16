defmodule AgentKit.Model.Scripted do
  @moduledoc """
  Replays answers: `opts[:script]` is a function of the messages so far
  (and the tools), or a list of replies taken in order. For tests and for
  eval replays, so the harness and the checks run without a model.
  """
  @behaviour AgentKit.Model

  @impl true
  def chat(messages, tools, opts) do
    case opts[:script] do
      fun when is_function(fun, 2) -> fun.(messages, tools)
      fun when is_function(fun, 1) -> fun.(messages)
      _ -> {:error, :no_script}
    end
  end
end
