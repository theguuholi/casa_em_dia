defmodule CasaEmDiaWeb.PlanningPreviewLive.Form do
  use CasaEmDiaWeb, :live_view
  import CasaEmDiaWeb.PlanningPreviewLive.Components
  alias CasaEmDiaWeb.PlanningPreviewLive.Samples

  @impl true
  def handle_params(params, _url, socket) do
    editing? = socket.assigns.live_action == :edit
    expense = if editing?, do: hd(Samples.scenario("filled").expenses)

    {:noreply,
     assign(socket,
       page_title: "Gasto da etapa — prévia",
       editing?: editing?,
       expense: expense,
       calendar_params: Map.take(params, ["start_date", "completed", "project_months"])
     )}
  end
end
