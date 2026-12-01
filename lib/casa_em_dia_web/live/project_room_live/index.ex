defmodule CasaEmDiaWeb.ProjectRoomLive.Index do
  use CasaEmDiaWeb, :live_view
  alias CasaEmDia.Programs
  alias CasaEmDia.Projects

  @impl true
  def mount(%{"project_id" => id}, _session, socket) do
    scope = socket.assigns.current_scope
    project = Projects.get_project!(scope, id)
    program = Programs.get_program(scope, id)
    params = Programs.form_params(program)

    {:ok,
     socket
     |> assign(
       page_title: "Ambientes — #{project.name}",
       project: project,
       program: program,
       params: params,
       form: to_form(Programs.change_program(scope, program, params), as: :program),
       add_form: to_form(%{"name" => ""}, as: :new_room),
       suggestions: Programs.suggestions(),
       typologies: Programs.typologies(),
       summary: Programs.summary(program),
       status: "As alterações são salvas automaticamente.",
       undo_params: nil
     )
     |> assign_idle_rooms()}
  end

  @impl true
  def handle_event("new-room-change", %{"new_room" => params}, socket) do
    {:noreply, assign(socket, add_form: to_form(params, as: :new_room))}
  end

  def handle_event("validate", %{"program" => params}, socket) do
    {:noreply, socket |> assign(undo_params: nil) |> persist(normalize_params(params))}
  end

  def handle_event("add", %{"new_room" => %{"name" => name}}, socket) do
    room = %{
      "id" => Ecto.UUID.generate(),
      "name" => name,
      "priority" => "need",
      "area" => "",
      "frequency" => ""
    }

    params = Map.update!(socket.assigns.params, "rooms", &(&1 ++ [room]))

    {:noreply,
     socket
     |> assign(undo_params: nil, add_form: to_form(%{"name" => ""}, as: :new_room))
     |> persist(params)}
  end

  def handle_event("remove", %{"id" => id}, socket) do
    params =
      Map.update!(
        socket.assigns.params,
        "rooms",
        &Enum.reject(&1, fn room -> room["id"] == id end)
      )

    {:noreply, socket |> assign(undo_params: socket.assigns.params) |> persist(params)}
  end

  def handle_event("undo", _params, socket) do
    params = socket.assigns.undo_params || socket.assigns.params
    {:noreply, socket |> assign(undo_params: nil) |> persist(params)}
  end

  defp persist(socket, params) do
    scope = socket.assigns.current_scope

    case Programs.save_program(scope, socket.assigns.program, params) do
      {:ok, program} ->
        socket
        |> assign(
          program: program,
          params: Programs.form_params(program),
          form: to_form(Programs.change_program(scope, program, params), as: :program),
          summary: Programs.summary(program),
          status: "Salvo"
        )
        |> assign_idle_rooms()

      {:error, changeset} ->
        assign(socket,
          params: params,
          form: to_form(changeset, as: :program, action: :validate),
          status:
            "Alterações não salvas. Revise os campos; o resumo mantém os últimos valores salvos."
        )
    end
  end

  defp assign_idle_rooms(socket) do
    ids = socket.assigns.program.rooms |> Enum.filter(&Programs.idle?/1) |> Enum.map(& &1.id)
    assign(socket, idle_ids: ids)
  end

  defp normalize_params(params) do
    rooms =
      params
      |> Map.get("rooms", %{})
      |> Enum.sort_by(fn {index, _room} -> String.to_integer(index) end)
      |> Enum.map(fn {_index, room} -> room end)

    Map.put(params, "rooms", rooms)
  end
end
