defmodule CasaEmDia.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      CasaEmDiaWeb.Telemetry,
      CasaEmDia.Repo,
      {DNSCluster, query: Application.get_env(:casa_em_dia, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: CasaEmDia.PubSub},
      # Start the Finch HTTP client for sending emails
      {Finch, name: CasaEmDia.Finch},
      # Start a worker by calling: CasaEmDia.Worker.start_link(arg)
      # {CasaEmDia.Worker, arg},
      # Start to serve requests, typically the last entry
      CasaEmDiaWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: CasaEmDia.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    CasaEmDiaWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
