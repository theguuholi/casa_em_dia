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
  @fields %{
    1 =>
      ~w(area_m2 slope_percent property_type solar_orientation network_available individual_registration)a,
    2 => ~w(asking_price market_reference_price infrastructure_estimate)a,
    3 => [:checks]
  }

  @impl true
  def mount(_params, _session, socket), do: {:ok, assign(socket, project: nil, steps: @steps)}

  @impl true
  def handle_params(%{"project_id" => id} = params, uri, socket) do
    project = Projects.get_project!(socket.assigns.current_scope, id)
    socket = load_form(socket, project)

    step =
      case Map.get(params, "step") do
        step when step in ~w(1 2 3 4) -> String.to_integer(step)
        _ -> 1
      end

    {:noreply,
     assign(socket,
       step: step,
       component: Map.fetch!(@components, step),
       path: URI.parse(uri).path
     )}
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
        socket = assign_form(socket, changeset, changeset.action)

        {:noreply,
         push_patch(socket,
           to: "#{socket.assigns.path}?#{URI.encode_query(%{step: error_step(changeset)})}"
         )}
    end
  end

  defp load_form(socket, project) do
    if socket.assigns.project && socket.assigns.project.id == project.id do
      assign(socket, :project, project)
    else
      initialize_form(socket, project)
    end
  end

  defp initialize_form(socket, project) do
    land = Lands.get_land(socket.assigns.current_scope, project.id)
    socket = assign(socket, project: project, page_title: "Terreno — #{project.name}")

    case {socket.assigns.live_action, land} do
      {:new, %{}} ->
        push_navigate(socket, to: ~p"/projects/#{project}/land/edit")

      {:edit, nil} ->
        push_navigate(socket, to: ~p"/projects/#{project}/land/new")

      _ ->
        assign_form(socket, Lands.change_land(socket.assigns.current_scope, project.id, %{}), nil)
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

  defp error_step(changeset) do
    errors = Keyword.keys(changeset.errors)
    invalid_checks? = Enum.any?(Map.get(changeset.changes, :checks, []), &(!&1.valid?))
    errors = if invalid_checks?, do: [:checks | errors], else: errors

    Enum.find(1..3, 4, fn step ->
      Enum.any?(Map.fetch!(@fields, step), &(&1 in errors))
    end)
  end
end
