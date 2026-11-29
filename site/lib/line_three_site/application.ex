defmodule LineThreeSite.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      LineThreeSiteWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:line_three_site, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: LineThreeSite.PubSub},
      # Before the endpoint, so no request finds the figures missing.
      LineThreeSite.Figures.Loader,
      # Engine work runs only under this supervisor.
      {Task.Supervisor, name: LineThreeSite.TaskSupervisor},
      LineThreeSiteWeb.Endpoint
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: LineThreeSite.Supervisor)
  end

  # Tell Phoenix to update the endpoint configuration on a hot upgrade.
  @impl true
  def config_change(changed, _new, removed) do
    LineThreeSiteWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
