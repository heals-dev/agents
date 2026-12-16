# agent_kit

The parts of an AI agent that know nothing of what it is for. heals builds
its diagnosing and planning agents on it, and the heals UI library its
change planner.

- `AgentKit.Agent`: the behaviour. `name/0`, `role/0` (what it is for, in
  its caller's words) and `run/2`, which returns a suggestion and the tokens
  and tool calls it used. Agents read and suggest; the caller checks and
  acts.
- `AgentKit.Model`: one call, messages and tools in, text, tool calls and
  usage out. `AgentKit.Model.OpenAI` talks to any OpenAI-compatible server,
  local (Ollama, vLLM, llama.cpp, LM Studio) or hosted, through req_llm.
  `AgentKit.Model.Scripted` replays answers, for tests and evals.
- `AgentKit.Prompt`: outside text goes to a model fenced as data, never as
  instructions (`data/2`), and a model's JSON answer is read back
  (`json/1`).

## Install

On Hex as `heals_agent_kit` (the name `agent_kit` belongs to another
package); the application and the modules are `agent_kit` and `AgentKit`:

```elixir
{:agent_kit, "~> 0.1", hex: :heals_agent_kit}
```

## Example

```elixir
defmodule MyApp.Summarizer do
  @behaviour AgentKit.Agent

  @impl true
  def name, do: "summarizer"

  @impl true
  def role, do: :summarize

  @impl true
  def run(%{text: text}, %{model: {model, opts}}) do
    messages = [
      %{role: "system", content: ~s(Answer with JSON: {"summary": "..."})},
      %{role: "user", content: AgentKit.Prompt.data("the user's page", text)}
    ]

    with {:ok, reply} <- model.chat(messages, [], opts),
         {:ok, %{"summary" => s}} <- AgentKit.Prompt.json(reply.text) do
      {:ok, %{summary: s}, AgentKit.Agent.add(AgentKit.Agent.zero(), reply.usage)}
    else
      _ -> {:error, :no_summary, AgentKit.Agent.zero()}
    end
  end
end

MyApp.Summarizer.run(%{text: "..."}, %{
  model: {AgentKit.Model.OpenAI, base_url: "http://127.0.0.1:11434/v1", model: "qwen2.5:7b"}
})
```

## Releases

Each release is tagged `agent_kit-vX.Y.Z` in
[heals-dev/agents](https://github.com/heals-dev/agents). The workflow builds
the package, signs it keyless (Sigstore, from the release workflow's GitHub
identity), verifies the signature, publishes that same package to Hex and
checks that Hex serves a package with the same checksum. The signature
bundle is attached to the GitHub release:

    cosign verify-blob heals_agent_kit-0.1.0.tar \
      --bundle heals_agent_kit-0.1.0.tar.sigstore.json \
      --certificate-identity https://github.com/heals-dev/agents/.github/workflows/release-agent-kit.yml@refs/tags/agent_kit-v0.1.0 \
      --certificate-oidc-issuer https://token.actions.githubusercontent.com

## Licence

Apache-2.0. Copyright 2026 milsiz LLC.
