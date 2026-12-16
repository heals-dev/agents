defmodule AgentKit.ModelTest do
  @moduledoc "The OpenAI-compatible model connection, against a fake server; the scripted model; cost."
  use ExUnit.Case, async: false

  alias AgentKit.Model
  alias AgentKit.Model.{OpenAI, Scripted}

  @port 17_497

  defmodule Fake do
    @moduledoc false
    import Plug.Conn

    def init(o), do: o

    def call(conn, _) do
      {:ok, body, conn} = read_body(conn)
      req = Jason.decode!(body)

      send(
        :persistent_term.get({__MODULE__, :test}),
        {:request, conn.request_path, req, get_req_header(conn, "authorization")}
      )

      message =
        if req["tools"] in [nil, []],
          do: %{"role" => "assistant", "content" => ~s({"steps": []})},
          else: %{
            "role" => "assistant",
            "content" => nil,
            "tool_calls" => [
              %{
                "id" => "call_1",
                "type" => "function",
                "function" => %{"name" => "introspect", "arguments" => ~s({"query":"vm"})}
              }
            ]
          }

      resp = %{
        "id" => "x",
        "object" => "chat.completion",
        "created" => 1,
        "model" => req["model"],
        "choices" => [%{"index" => 0, "message" => message, "finish_reason" => "stop"}],
        "usage" => %{"prompt_tokens" => 11, "completion_tokens" => 7, "total_tokens" => 18}
      }

      conn |> put_resp_content_type("application/json") |> send_resp(200, Jason.encode!(resp))
    end
  end

  setup do
    :persistent_term.put({Fake, :test}, self())
    start_supervised!({Bandit, plug: Fake, ip: {127, 0, 0, 1}, port: @port})
    on_exit(fn -> :persistent_term.erase({Fake, :test}) end)
    %{opts: [model: "qwen2.5:7b", base_url: "http://127.0.0.1:#{@port}/v1"]}
  end

  test "a tool call comes back as name and decoded args, with usage", %{opts: opts} do
    tools = [
      %{
        name: "introspect",
        description: "Ask the probe",
        parameters: %{"type" => "object", "properties" => %{"query" => %{"type" => "string"}}}
      }
    ]

    messages = [
      %{role: "system", content: "s"},
      %{role: "user", content: "u"},
      %{
        role: "assistant",
        content: "",
        tool_calls: [%{id: "c0", name: "introspect", args: %{"query" => "vm"}}]
      },
      %{role: "tool", tool_call_id: "c0", content: "{}"},
      %{role: "assistant", content: "ok"}
    ]

    assert {:ok,
            %{
              tool_calls: [%{id: "call_1", name: "introspect", args: %{"query" => "vm"}}],
              usage: %{input: 11, output: 7}
            }} = OpenAI.chat(messages, tools, opts)

    assert_received {:request, "/v1/chat/completions", req, _auth}
    assert req["model"] == "qwen2.5:7b"
    assert [%{"function" => %{"name" => "introspect"}}] = req["tools"]
  end

  test "text without tools; a key from a file; a missing key file is an error", %{opts: opts} do
    file = Path.join(System.tmp_dir!(), "heals-model-key-#{System.unique_integer([:positive])}")
    File.write!(file, "sk-test\n")
    on_exit(fn -> File.rm(file) end)

    assert {:ok, %{text: ~s({"steps": []}), tool_calls: []}} =
             OpenAI.chat(
               [%{role: "user", content: "u"}],
               [],
               Keyword.put(opts, :api_key_file, file)
             )

    assert_received {:request, _, _, ["Bearer sk-test"]}

    assert {:error, {:api_key_file, :enoent}} =
             OpenAI.chat(
               [%{role: "user", content: "u"}],
               [],
               Keyword.put(opts, :api_key_file, file <> "-gone")
             )
  end

  test "an unreachable server is an error, never a crash" do
    assert {:error, _} =
             OpenAI.chat([%{role: "user", content: "u"}], [],
               model: "m",
               base_url: "http://127.0.0.1:1/v1",
               timeout_ms: 500
             )
  end

  test "the scripted model replays its script, or says it has none" do
    reply = %{text: "t", tool_calls: [], usage: %{input: 1, output: 2}}
    assert {:ok, ^reply} = Scripted.chat([], [], script: fn _ -> {:ok, reply} end)
    assert {:error, :no_script} = Scripted.chat([], [], [])
    assert {:ok, :both} = Scripted.chat([], [:t], script: fn [], [:t] -> {:ok, :both} end)
  end

  test "a bad option is an error, never a crash" do
    assert {:error, {:model, _}} = OpenAI.chat([%{role: "user", content: "u"}], [], [])
  end

  test "cost: per million tokens, 0 without a price" do
    assert Model.cost("m", %{input: 1_000_000, output: 500_000}, %{"m" => {2.0, 4.0}}) == 4.0
    assert Model.cost("local", %{input: 10, output: 10}, %{}) == 0.0
    assert Model.cost("local", %{input: 10, output: 10}, nil) == 0.0
  end
end
