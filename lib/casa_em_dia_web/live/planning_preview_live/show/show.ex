defmodule CasaEmDiaWeb.PlanningPreviewLive.Show do
  use CasaEmDiaWeb, :live_view
  import CasaEmDiaWeb.PlanningPreviewLive.Components
  alias CasaEmDia.Planning
  alias CasaEmDia.Planning.Schedule
  alias CasaEmDiaWeb.PlanningPreviewLive.Samples

  @impl true
  def handle_params(params, _url, socket) do
    {:ok, date} = params["start_date"] |> Samples.parse_start() |> valid_date()

    project =
      if params["project_id"],
        do: CasaEmDia.Projects.get_project!(socket.assigns.current_scope, params["project_id"])

    timeline =
      if project,
        do: Planning.timeline(socket.assigns.current_scope, project, date),
        else: Samples.timeline(date)

    stage =
      Enum.find(timeline.stages, hd(timeline.stages), &(to_string(&1.id) == params["stage"]))

    checklist = Samples.checklist(params["checked"])

    scenario =
      if stage.id == 1 and is_nil(project),
        do: Samples.scenario(params["state"]),
        else: %{Samples.scenario("empty") | balance: stage.amount}

    registration_projects =
      case params["project_id"] do
        nil -> CasaEmDia.Projects.list_projects(socket.assigns.current_scope)
        id -> [CasaEmDia.Projects.get_project!(socket.assigns.current_scope, id)]
      end

    {:noreply,
     assign(socket,
       project: project,
       registration_projects: registration_projects,
       page_title: "#{stage.name} — prévia",
       stage: stage,
       cost_items: Samples.cost_items(stage, scenario),
       checked_ids: checklist.checked_ids,
       progress: checklist.stage_progress[stage.id],
       checklist_form: to_form(Map.new(checklist.checked_ids, &{&1, true}), as: :checklist),
       calendar_params:
         if(params["start_date"] == Date.to_iso8601(date),
           do: Map.take(params, ["start_date", "checked", "project_id"]),
           else: Map.take(params, ["checked", "project_id"])
         ),
       stage_months: Schedule.stage_months(stage, timeline.months),
       scenario: scenario
     )}
  end

  @impl true
  def handle_event("change_checklist", %{"checklist" => values}, socket) do
    stage_id = to_string(socket.assigns.stage.id)
    retained = Enum.reject(socket.assigns.checked_ids, &String.starts_with?(&1, stage_id <> "-"))
    selected = for {id, "true"} <- values, String.starts_with?(id, stage_id <> "-"), do: id
    checked = Samples.checklist(Enum.join(retained ++ selected, ",")).checked_ids
    params = Map.put(socket.assigns.calendar_params, "checked", Enum.join(checked, ","))

    {:noreply,
     push_patch(socket,
       to:
         ~p"/planning-preview/stage?#{Map.merge(params, %{"stage" => stage_id, "state" => socket.assigns.scenario.key})}"
     )}
  end

  defp valid_date({:ok, date}), do: {:ok, date}
  defp valid_date({:error, _}), do: {:ok, Date.utc_today()}
end
