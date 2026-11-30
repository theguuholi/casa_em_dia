defmodule CasaEmDiaWeb.ProjectLive.Index do
  use CasaEmDiaWeb, :live_view

  alias CasaEmDia.Projects

  @impl true
  def mount(_params, _session, socket) do
    projects = Projects.list_projects(socket.assigns.current_user)

    {:ok,
     socket
     |> assign(page_title: "Meus projetos", empty?: projects == [])
     |> stream(:projects, projects)}
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    project = Projects.get_project!(socket.assigns.current_user, id)
    {:ok, _project} = Projects.delete_project(socket.assigns.current_user, project)
    empty? = Projects.list_projects(socket.assigns.current_user) == []

    {:noreply,
     socket
     |> stream_delete(:projects, project)
     |> assign(empty?: empty?)
     |> put_flash(:info, "Projeto excluído.")}
  end
end
