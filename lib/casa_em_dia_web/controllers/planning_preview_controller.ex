defmodule CasaEmDiaWeb.PlanningPreviewController do
  @moduledoc "Authenticated read-only screens for reviewing the planning design before persistence exists."
  use CasaEmDiaWeb, :controller
  alias CasaEmDiaWeb.PlanningPreviewSamples, as: Samples

  @doc "Renders the static timeline, without loading an owned project."
  @spec index(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def index(conn, _params), do: render(conn, :timeline, Samples.timeline())

  @doc "Renders fixed stage details in an empty, filled or over-budget scenario."
  @spec stage(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def stage(conn, params) do
    render(conn, :stage,
      page_title: "Projetos e aprovações — prévia",
      stage: hd(Samples.stages()),
      scenario: Samples.scenario(params["state"])
    )
  end

  @doc "Renders an inert new or edit expense form. There is no write route."
  @spec expense(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def expense(conn, _params) do
    editing? = String.ends_with?(conn.request_path, "/edit")
    expense = if editing?, do: hd(Samples.scenario("filled").expenses)

    render(conn, :expense,
      page_title: "Gasto da etapa — prévia",
      editing?: editing?,
      expense: expense
    )
  end
end
