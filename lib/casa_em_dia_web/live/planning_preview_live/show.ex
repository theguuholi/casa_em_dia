defmodule CasaEmDiaWeb.PlanningPreviewLive.Show do
  use CasaEmDiaWeb, :live_view
  import CasaEmDiaWeb.PlanningPreviewLive.Components
  alias CasaEmDiaWeb.PlanningPreviewLive.Samples

  @impl true
  def handle_params(params, _url, socket) do
    {:ok, date} = params["start_date"] |> Samples.parse_start() |> valid_date()
    timeline = Samples.timeline(date, Samples.project_months(params["project_months"]))

    {:noreply,
     assign(socket,
       page_title: "Projetos e aprovações — prévia",
       stage: hd(timeline.stages),
       calendar_params:
         if(params["start_date"] == Date.to_iso8601(date),
           do: Map.take(params, ["start_date", "completed", "project_months"]),
           else: Map.take(params, ["completed", "project_months"])
         ),
       stage_months: Enum.take(timeline.months, timeline.project_months),
       scenario: Samples.scenario(params["state"])
     )}
  end

  defp valid_date({:ok, date}), do: {:ok, date}
  defp valid_date({:error, _}), do: {:ok, Date.utc_today()}
end
