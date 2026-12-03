defmodule CasaEmDiaWeb.PlanningPreviewLive.Index do
  use CasaEmDiaWeb, :live_view
  import CasaEmDiaWeb.PlanningPreviewLive.Components
  alias CasaEmDiaWeb.PlanningPreviewLive.Samples

  @impl true
  def handle_params(params, _url, socket) do
    checklist = Samples.checklist(params["checked"])

    socket =
      socket
      |> assign(checklist)
      |> assign(
        checklist_form: to_form(Map.new(checklist.checked_ids, &{&1, true}), as: :checklist)
      )

    case Samples.parse_start(params["start_date"]) do
      {:ok, date} ->
        {:noreply,
         socket
         |> assign(Samples.timeline(date))
         |> assign(
           calendar_params: Map.take(params, ["start_date", "checked"]),
           date_error: nil,
           date_form: to_form(%{"start_date" => Date.to_iso8601(date)}, as: :calendar)
         )}

      {:error, _} ->
        {:noreply,
         socket
         |> assign(Samples.timeline(Date.utc_today()))
         |> assign(
           calendar_params: Map.take(params, ["checked"]),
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

  def handle_event("change_checklist", %{"stage" => stage_id, "checklist" => values}, socket) do
    retained = Enum.reject(socket.assigns.checked_ids, &String.starts_with?(&1, stage_id <> "-"))
    selected = for {id, "true"} <- values, String.starts_with?(id, stage_id <> "-"), do: id
    checked = Samples.checklist(Enum.join(retained ++ selected, ",")).checked_ids
    params = Map.put(socket.assigns.calendar_params, "checked", Enum.join(checked, ","))
    {:noreply, push_patch(socket, to: ~p"/planning-preview?#{params}")}
  end
end
