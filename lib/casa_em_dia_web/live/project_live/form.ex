defmodule CasaEmDiaWeb.ProjectLive.Form do
  use CasaEmDiaWeb, :live_view

  alias CasaEmDia.Geography
  alias CasaEmDia.Projects
  alias CasaEmDia.Projects.Project

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, states: Geography.list_states())}
  end

  @impl true
  def handle_params(params, _url, socket) do
    project =
      case socket.assigns.live_action do
        :new -> %Project{}
        :edit -> Projects.get_project!(socket.assigns.current_scope, params["id"])
      end

    changeset = Projects.change_project(socket.assigns.current_scope, project)
    title = if socket.assigns.live_action == :new, do: "Novo projeto", else: "Editar projeto"

    {:noreply,
     assign(socket,
       project: project,
       page_title: title,
       city_search: "",
       cities: Geography.list_cities(project.state_id),
       form: to_form(changeset),
       similar_projects: []
     )}
  end

  @impl true
  def handle_event("validate", %{"project" => attrs} = params, socket) do
    {attrs, search} =
      case params["_target"] do
        ["project", "state_id"] -> {Map.put(attrs, "city_ibge_code", ""), ""}
        ["city_search"] -> {Map.put(attrs, "city_ibge_code", ""), params["city_search"]}
        _ -> {attrs, socket.assigns.city_search}
      end

    changeset =
      Projects.change_project(socket.assigns.current_scope, socket.assigns.project, attrs)

    {:noreply, update_form(socket, changeset, search, :validate)}
  end

  def handle_event("save", %{"project" => attrs}, socket) do
    result =
      case socket.assigns.live_action do
        :new ->
          Projects.create_project(socket.assigns.current_scope, attrs)

        :edit ->
          Projects.update_project(socket.assigns.current_scope, socket.assigns.project, attrs)
      end

    case result do
      {:ok, project} ->
        {:noreply,
         socket
         |> put_flash(:info, "Projeto salvo.")
         |> push_navigate(to: ~p"/projects/#{project}")}

      {:error, changeset} ->
        {:noreply, update_form(socket, changeset, socket.assigns.city_search, changeset.action)}
    end
  end

  defp update_form(socket, changeset, search, action) do
    state_id = Ecto.Changeset.get_field(changeset, :state_id)

    assign(socket,
      form: to_form(changeset, action: action),
      city_search: search,
      cities: Geography.list_cities(state_id, search),
      similar_projects: Projects.similar_projects(socket.assigns.current_scope, changeset)
    )
  end
end
