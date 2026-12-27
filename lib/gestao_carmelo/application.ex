defmodule GestaoCarmelo.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      GestaoCarmeloWeb.Telemetry,
      GestaoCarmelo.Repo,
      {Oban, Application.fetch_env!(:gestao_carmelo, Oban)},
      {DNSCluster, query: Application.get_env(:gestao_carmelo, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: GestaoCarmelo.PubSub},
      # Start a worker by calling: GestaoCarmelo.Worker.start_link(arg)
      # {GestaoCarmelo.Worker, arg},
      # Rate limiter em ETS para proteger POST /users/log-in
      GestaoCarmeloWeb.Plugs.LoginRateLimiter,
      # Start to serve requests, typically the last entry
      GestaoCarmeloWeb.Endpoint
    ]

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: GestaoCarmelo.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    GestaoCarmeloWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
