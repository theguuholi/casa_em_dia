defmodule CasaEmDiaWeb.ProjectLandLive.Show do
  use CasaEmDiaWeb, :live_view
  alias CasaEmDia.Lands
  alias CasaEmDia.Lands.Presentation
  alias CasaEmDia.Projects
  alias CasaEmDiaWeb.ProjectLandLive.Dashboard

  @impl true
  def mount(_params, _session, socket), do: {:ok, socket}

  @impl true
  def handle_params(%{"project_id" => id}, _url, socket) do
    project = Projects.get_project!(socket.assigns.current_scope, id)
    land = Lands.get_land(socket.assigns.current_scope, project.id)
    dashboard = if land, do: Presentation.dashboard(land)

    {:noreply,
     assign(socket,
       project: project,
       land: land,
       dashboard: dashboard,
       page_title: "Terreno — #{project.name}"
     )}
  end
end
