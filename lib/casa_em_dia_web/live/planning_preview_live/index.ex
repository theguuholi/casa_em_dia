defmodule CasaEmDiaWeb.PlanningPreviewLive.Index do
  use CasaEmDiaWeb, :live_view
  import CasaEmDiaWeb.PlanningPreviewLive.Components
  alias CasaEmDiaWeb.PlanningPreviewLive.Samples

  @impl true
  def handle_params(params, _url, socket) do
    project =
      if params["project_id"],
        do: CasaEmDia.Projects.get_project!(socket.assigns.current_scope, params["project_id"])

    checklist = Samples.checklist(params["checked"])

    checklist =
      if project do
        saved =
          ["survey", "architecture", "complementary", "approvals"]
          |> Enum.with_index(1)
          |> Enum.filter(fn {key, _} -> key in project.design_checked_items end)
          |> Enum.map(fn {_, index} -> "1-#{index}" end)

        other = Enum.reject(checklist.checked_ids, &String.starts_with?(&1, "1-"))
        Samples.checklist(Enum.join(saved ++ other, ","))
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
         |> assign(Samples.timeline(date))
         |> assign(
           calendar_params: Map.take(params, ["start_date", "checked", "project_id"]),
           date_error: nil,
           date_form: to_form(%{"start_date" => Calendar.strftime(date, "%Y-%m")}, as: :calendar)
         )}

      {:error, _} ->
        {:noreply,
         socket
         |> assign(Samples.timeline(Date.utc_today()))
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
end
