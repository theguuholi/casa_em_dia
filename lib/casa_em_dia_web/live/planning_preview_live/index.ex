defmodule CasaEmDiaWeb.PlanningPreviewLive.Index do
  use CasaEmDiaWeb, :live_view
  import CasaEmDiaWeb.PlanningPreviewLive.Components
  alias CasaEmDiaWeb.PlanningPreviewLive.Samples

  @impl true
  def handle_params(params, _url, socket) do
    completed = Samples.completed_ids(params["completed"])

    socket = assign(socket, completed_ids: completed)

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

  def handle_event("toggle_completion", %{"id" => id}, socket) do
    completed = socket.assigns.completed_ids
    updated = if id in completed, do: List.delete(completed, id), else: completed ++ [id]
    params = Map.put(socket.assigns.calendar_params, "completed", Enum.join(updated, ","))
    {:noreply, push_patch(socket, to: ~p"/planning-preview?#{params}")}
  end
end
