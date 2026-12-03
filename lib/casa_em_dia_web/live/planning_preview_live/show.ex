defmodule CasaEmDiaWeb.PlanningPreviewLive.Show do
  use CasaEmDiaWeb, :live_view
  import CasaEmDiaWeb.PlanningPreviewLive.Components
  alias CasaEmDiaWeb.PlanningPreviewLive.Samples

  @impl true
  def handle_params(params, _url, socket) do
    {:noreply,
     assign(socket,
       page_title: "Projetos e aprovações — prévia",
       stage: hd(Samples.stages()),
       scenario: Samples.scenario(params["state"])
     )}
  end
end
