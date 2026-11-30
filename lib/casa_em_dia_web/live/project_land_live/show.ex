defmodule CasaEmDiaWeb.ProjectLandLive.Show do
  use CasaEmDiaWeb, :live_view
  alias CasaEmDia.Lands
  alias CasaEmDia.Lands.Presentation
  alias CasaEmDia.Projects

  @impl true
  def mount(_params, _session, socket), do: {:ok, socket}

  @impl true
  def handle_params(%{"project_id" => id}, _url, socket) do
    project = Projects.get_project!(socket.assigns.current_scope, id)
    land = Lands.get_land(socket.assigns.current_scope, project.id)
    rows = if land, do: Presentation.analysis_rows(land), else: []

    {:noreply,
     assign(socket,
       project: project,
       land: land,
       analysis_rows: rows,
       page_title: "Terreno — #{project.name}"
     )}
  end
end
