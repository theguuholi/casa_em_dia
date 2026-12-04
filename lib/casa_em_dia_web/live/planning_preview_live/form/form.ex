defmodule CasaEmDiaWeb.PlanningPreviewLive.Form do
  use CasaEmDiaWeb, :live_view
  import CasaEmDiaWeb.PlanningPreviewLive.Components
  alias CasaEmDiaWeb.PlanningPreviewLive.Samples

  @impl true
  def handle_params(params, _url, socket) do
    editing? = socket.assigns.live_action == :edit
    expense = if editing?, do: hd(Samples.scenario("filled").expenses)

    registration_projects =
      case params["project_id"] do
        nil -> CasaEmDia.Projects.list_projects(socket.assigns.current_scope)
        id -> [CasaEmDia.Projects.get_project!(socket.assigns.current_scope, id)]
      end

    {:noreply,
     assign(socket,
       registration_projects: registration_projects,
       page_title: "Gasto da etapa — prévia",
       editing?: editing?,
       expense: expense,
       calendar_params: Map.take(params, ["start_date", "checked", "project_id"])
     )}
  end
end
