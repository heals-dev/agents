import Config

# The healer's config is the config (apps/healer/config/config.exs in the
# app checkout: HEALS_APP_PATH, else the one Mix fetched into deps/). Before
# the first `mix deps.get` there is none yet; deps.get needs none.
app =
  case System.get_env("HEALS_APP_PATH") do
    nil -> Path.expand("../deps/healer", __DIR__)
    p -> Path.expand(p, Path.expand("..", __DIR__))
  end

healer_config = Path.join(app, "apps/healer/config/config.exs")
if File.exists?(healer_config), do: import_config(healer_config)
