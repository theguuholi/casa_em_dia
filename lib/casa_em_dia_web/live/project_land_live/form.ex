defmodule CasaEmDiaWeb.ProjectLandLive.Form do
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
    socket = assign(socket, project: project, page_title: "Terreno — #{project.name}")

    case {socket.assigns.live_action, land} do
      {:new, %{}} ->
        {:noreply, push_navigate(socket, to: ~p"/projects/#{project}/land/edit")}

      {:edit, nil} ->
        {:noreply, push_navigate(socket, to: ~p"/projects/#{project}/land/new")}

      _ ->
        {:noreply,
         assign_form(
           socket,
           Lands.change_land(socket.assigns.current_scope, project.id, %{}),
           nil
         )}
    end
  end

  @impl true
  def handle_event("validate", %{"land" => attrs}, socket) do
    changeset = Lands.change_land(socket.assigns.current_scope, socket.assigns.project.id, attrs)
    {:noreply, assign_form(socket, changeset, :validate)}
  end

  def handle_event("save", %{"land" => attrs}, socket) do
    result =
      case socket.assigns.live_action do
        :new -> Lands.create_land(socket.assigns.current_scope, socket.assigns.project.id, attrs)
        :edit -> Lands.update_land(socket.assigns.current_scope, socket.assigns.project.id, attrs)
      end

    case result do
      {:ok, _land} ->
        {:noreply,
         socket
         |> put_flash(:info, "Terreno salvo.")
         |> push_navigate(to: ~p"/projects/#{socket.assigns.project}/land")}

      {:error, changeset} ->
        {:noreply, assign_form(socket, changeset, changeset.action)}
    end
  end

  defp assign_form(socket, changeset, action) do
    rows =
      if changeset.valid?,
        do: changeset |> Ecto.Changeset.apply_changes() |> Presentation.analysis_rows(),
        else: []

    assign(socket, form: to_form(changeset, as: :land, action: action), analysis_rows: rows)
  end
end
