defmodule CasaEmDiaWeb.PlanningPreviewLive.Index do
  use CasaEmDiaWeb, :live_view
  import CasaEmDiaWeb.PlanningPreviewLive.Components
  alias CasaEmDia.Planning
  alias CasaEmDiaWeb.PlanningPreviewLive.Samples

  @impl true
  def handle_params(params, _url, socket) do
    project =
      if params["project_id"],
        do: CasaEmDia.Projects.get_project!(socket.assigns.current_scope, params["project_id"])

    checklist = Samples.checklist(params["checked"])

    checklist =
      if project do
        summary = CasaEmDia.DesignCosts.summary(socket.assigns.current_scope, project.id)

        progress = %{
          items: summary.items,
          count: summary.completed_count,
          status: if(summary.completed?, do: "Concluída", else: "Em andamento")
        }

        completed = Enum.reject(checklist.completed_ids, &(&1 == "1"))
        completed = if summary.completed?, do: ["1" | completed], else: completed

        %{
          checklist
          | stage_progress: Map.put(checklist.stage_progress, 1, progress),
            completed_ids: completed
        }
      else
        checklist
      end

    socket =
      socket
      |> assign(checklist)
      |> assign(selected_id: params["selected"] || "1", project: project)

    case Samples.parse_start(params["start_date"]) do
      {:ok, date} ->
        {:noreply,
         socket
         |> assign(timeline(socket.assigns.current_scope, project, date))
         |> assign(
           calendar_params: Map.take(params, ["start_date", "checked", "project_id"]),
           date_error: nil,
           date_form: to_form(%{"start_date" => Calendar.strftime(date, "%Y-%m")}, as: :calendar)
         )}

      {:error, _} ->
        {:noreply,
         socket
         |> assign(timeline(socket.assigns.current_scope, project, Date.utc_today()))
         |> assign(
           calendar_params: Map.take(params, ["checked", "project_id"]),
           date_error: "Informe uma data válida.",
           date_form: to_form(%{"start_date" => ""}, as: :calendar)
         )}
    end
  end

  @impl true
  def handle_event("change_start", %{"calendar" => %{"start_date" => date}}, socket) do
    date = date <> "-01"

    case Samples.parse_start(date) do
      {:ok, _date} ->
        {:noreply,
         push_patch(socket,
           to:
             ~p"/planning-preview?#{socket.assigns.calendar_params |> Map.put("start_date", date) |> Map.put("selected", socket.assigns.selected_id)}"
         )}

      {:error, _} ->
        {:noreply, assign(socket, date_error: "Informe uma data válida.")}
    end
  end

  defp timeline(_scope, nil, date),
    do: Map.merge(Samples.timeline(date), %{land_balance: nil, funding_total: nil})

  defp timeline(scope, project, date), do: Planning.timeline(scope, project, date)
end
