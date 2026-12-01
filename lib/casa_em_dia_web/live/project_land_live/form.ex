defmodule CasaEmDiaWeb.ProjectLandLive.Form do
  use CasaEmDiaWeb, :live_view
  alias CasaEmDia.Lands
  alias CasaEmDia.Lands.Presentation
  alias CasaEmDia.Projects
  alias CasaEmDiaWeb.ProjectLandLive.Dashboard
  alias CasaEmDiaWeb.ProjectLandLive.Documents
  alias CasaEmDiaWeb.ProjectLandLive.Review
  alias CasaEmDiaWeb.ProjectLandLive.Terrain
  alias CasaEmDiaWeb.ProjectLandLive.Values

  @components %{1 => Terrain, 2 => Values, 3 => Documents, 4 => Review}
  @steps ["Terreno", "Valores", "Documentos", "Revisão"]
  @impl true
  def mount(%{"project_id" => id}, _session, socket) do
    project = Projects.get_project!(socket.assigns.current_scope, id)

    {:ok,
     socket
     |> assign(project: project, page_title: "Terreno — #{project.name}")
     |> assign(steps: @steps, components: @components)
     |> apply_action(socket.assigns.live_action)}
  end

  @impl true
  def handle_params(
        %{"project_id" => id} = params,
        uri,
        %{assigns: %{project: %{id: id}}} = socket
      ) do
    step = params |> Map.get("step", "1") |> String.to_integer()
    {:noreply, assign(socket, step: step, path: URI.parse(uri).path)}
  end

  def handle_params(_params, uri, socket) do
    uri = URI.parse(uri)
    {:noreply, push_navigate(socket, to: uri.path <> "?" <> (uri.query || ""))}
  end

  @impl true
  def handle_event("validate", %{"land" => attrs}, socket) do
    {:noreply, validate(socket, attrs)}
  end

  def handle_event("save", %{"step" => step} = params, socket) do
    socket = validate(socket, Map.get(params, "land", %{}))

    {:noreply,
     push_patch(socket, to: "#{socket.assigns.path}?#{URI.encode_query(%{step: step})}")}
  end

  def handle_event("save", params, socket) do
    attrs = Map.merge(socket.assigns.form.params, Map.get(params, "land", %{}))

    result =
      case socket.assigns.live_action do
        :new -> Lands.create_land(socket.assigns.current_scope, socket.assigns.project.id, attrs)
        :edit -> Lands.update_land(socket.assigns.current_scope, socket.assigns.project.id, attrs)
      end

    case result do
      {:ok, _land} ->
        {:noreply,
         socket
         |> put_flash(:info, "Terreno e diagnóstico salvos.")
         |> push_navigate(to: ~p"/projects/#{socket.assigns.project}/land")}

      {:error, changeset} ->
        {:noreply,
         socket
         |> assign_form(changeset, changeset.action)
         |> put_flash(:error, "Não foi possível salvar. Revise os campos das etapas.")}
    end
  end

  defp apply_action(socket, action) do
    %{current_scope: scope, project: project} = socket.assigns
    changeset = Lands.change_land(scope, project.id, %{})

    case {action, changeset.data.id} do
      {:new, id} when not is_nil(id) ->
        push_navigate(socket, to: ~p"/projects/#{project}/land/edit")

      {:edit, nil} ->
        push_navigate(socket, to: ~p"/projects/#{project}/land/new")

      _ ->
        assign_form(socket, changeset, nil)
    end
  end

  defp validate(socket, attrs) do
    attrs = Map.merge(socket.assigns.form.params, attrs)
    changeset = Lands.change_land(socket.assigns.current_scope, socket.assigns.project.id, attrs)
    assign_form(socket, changeset, :validate)
  end

  defp assign_form(socket, changeset, action) do
    assign(socket,
      form: to_form(changeset, as: :land, action: action),
      dashboard: Presentation.dashboard(changeset)
    )
  end
end
