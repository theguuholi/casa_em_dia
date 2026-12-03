defmodule CasaEmDiaWeb.PlanningPreviewLive.Index do
  use CasaEmDiaWeb, :live_view
  import CasaEmDiaWeb.PlanningPreviewLive.Components
  alias CasaEmDiaWeb.PlanningPreviewLive.Samples

  @impl true
  def handle_params(params, _url, socket) do
    completed = Samples.completed_ids(params["completed"])

    socket =
      assign(socket,
        completed_ids: completed,
        completion_form:
          to_form(Map.new(1..7, fn id -> {to_string(id), to_string(id) in completed} end),
            as: :completion
          )
      )

    case Samples.parse_start(params["start_date"]) do
      {:ok, date} ->
        {:noreply,
         socket
         |> assign(Samples.timeline(date))
         |> assign(
           calendar_params: Map.take(params, ["start_date", "completed"]),
           date_error: nil,
           date_form: to_form(%{"start_date" => Date.to_iso8601(date)}, as: :calendar)
         )}

      {:error, _} ->
        {:noreply,
         socket
         |> assign(Samples.timeline(Date.utc_today()))
         |> assign(
           calendar_params: Map.take(params, ["completed"]),
           date_error: "Informe uma data válida.",
           date_form: to_form(%{"start_date" => ""}, as: :calendar)
         )}
    end
  end

  @impl true
  def handle_event("change_start", %{"calendar" => %{"start_date" => date}}, socket) do
    case Samples.parse_start(date) do
      {:ok, _date} ->
        {:noreply,
         push_patch(socket,
           to:
             ~p"/planning-preview?#{Map.put(socket.assigns.calendar_params, "start_date", date)}"
         )}

      {:error, _} ->
        {:noreply, assign(socket, date_error: "Informe uma data válida.")}
    end
  end

  def handle_event("change_completion", %{"completion" => values}, socket) do
    completed =
      Enum.filter(socket.assigns.stages, fn stage -> values[to_string(stage.id)] == "true" end)

    params =
      Map.put(socket.assigns.calendar_params, "completed", Enum.map_join(completed, ",", & &1.id))

    {:noreply, push_patch(socket, to: ~p"/planning-preview?#{params}")}
  end
end
