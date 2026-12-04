defmodule CasaEmDiaWeb.SummaryMetricTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest

  describe "summary_metric/1 - indicador financeiro" do
    test "indicador apresenta rótulo, dinheiro e descrição em ambos os destaques", %{conn: conn} do
      for highlighted <- [true, false] do
        {:ok, view, _} =
          live_isolated(conn, CasaEmDiaWeb.ComponentHost,
            session: %{
              "module" => CasaEmDiaWeb.DataComponents,
              "component" => :summary_metric,
              "props" => %{
                id: "metric",
                label: "Previsto",
                value: Money.new(125_050),
                description: "Estimativa da etapa",
                highlighted: highlighted
              }
            }
          )

        assert has_element?(view, "div > dt", "Previsto")
        assert has_element?(view, "div > dd#metric", "R$1,250.50")
        assert has_element?(view, "div > dd:last-child", "Estimativa da etapa")
      end
    end
  end
end
