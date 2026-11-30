defmodule CasaEmDiaWeb.ProjectLive.Show do
  use CasaEmDiaWeb, :live_view

  alias CasaEmDia.Projects

  @impl true
  def mount(_params, _session, socket), do: {:ok, socket}

  @impl true
  def handle_params(%{"id" => id}, _url, socket) do
    project = Projects.get_project!(socket.assigns.current_scope, id)

    standard =
      Map.fetch!(%{low: "Baixo", normal: "Normal", high: "Alto"}, project.construction_standard)

    {:noreply, assign(socket, project: project, standard: standard, page_title: project.name)}
  end
end
