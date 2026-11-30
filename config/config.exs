# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :money,
  default_currency: :BRL,
  separator: ".",
  delimiter: ",",
  symbol: true,
  symbol_space: true,
  minus_sign_first: false

config :casa_em_dia,
  ecto_repos: [CasaEmDia.Repo],
  generators: [timestamp_type: :utc_datetime, binary_id: true]

# Scope metadata follows Phoenix 1.8; Phoenix 1.7 generators still require manual scoping.
config :casa_em_dia, :scopes,
  user: [
    default: true,
    module: CasaEmDia.Accounts.Scope,
    assign_key: :current_scope,
    access_path: [:user, :id],
    schema_key: :owner_id,
    schema_type: :binary_id,
    schema_table: :users,
    test_data_fixture: CasaEmDia.AccountsFixtures,
    test_setup_helper: :register_and_log_in_user
  ]

# Configures the endpoint
config :casa_em_dia, CasaEmDiaWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: CasaEmDiaWeb.ErrorHTML, json: CasaEmDiaWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: CasaEmDia.PubSub,
  live_view: [signing_salt: "xzsFDBRI"]

# Configures the mailer
#
# By default it uses the "Local" adapter which stores the emails
# locally. You can see the emails in your browser, at "/dev/mailbox".
#
# For production it's recommended to configure a different adapter
# at the `config/runtime.exs`.
config :casa_em_dia, CasaEmDia.Mailer, adapter: Swoosh.Adapters.Local
config :casa_em_dia, :email_sender, {"Casa em Dia", "contact@example.com"}

# Configure esbuild (the version is required)
config :esbuild,
  version: "0.17.11",
  casa_em_dia: [
    args:
      ~w(js/app.js --bundle --target=es2017 --outdir=../priv/static/assets --external:/fonts/* --external:/images/*),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)}
  ]

# Configure tailwind (the version is required)
config :tailwind,
  version: "3.4.3",
  casa_em_dia: [
    args: ~w(
      --config=tailwind.config.js
      --input=css/app.css
      --output=../priv/static/assets/app.css
    ),
    cd: Path.expand("../assets", __DIR__)
  ]

# Configures Elixir's Logger
config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
