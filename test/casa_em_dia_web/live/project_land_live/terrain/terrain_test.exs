defmodule CasaEmDiaWeb.ProjectLandLive.TerrainTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  describe "Terrain component — handle_event/3 interactions" do
    setup :register_and_log_in_user
    setup %{user: user}, do: %{project: project_fixture(user)}

    test "given complete inputs, when changing risk factors, then the calculated diagnosis follows the model",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")
      checks = Map.new(0..5, &{to_string(&1), %{answer: "yes"}})

      attrs =
        land_attributes(%{
          checks: checks,
          infrastructure_estimate: ""
        })

      view |> form("#land-form", land: attrs) |> render_change()
      assert has_element?(view, "#land-analysis-title", "Diagnóstico do terreno")
      assert has_element?(view, "#land-analysis dd", "Baixo")
      assert has_element?(view, "#land-analysis dd", "Neutro")
      assert has_element?(view, "#land-analysis dd", "R$300,000.00")
      assert has_element?(view, "#land-analysis dd", "R$20,000.00")
      assert has_element?(view, "#land-analysis dd", "Terreno seguro")
      assert has_element?(view, "#land-applicability", "construção em terreno próprio")

      view
      |> form("#land-form", land: %{solar_orientation: "west", asking_price: "330000"})
      |> render_change()

      assert has_element?(view, "#land-analysis dd", "Risco alto — fachada oeste")

      assert has_element?(
               view,
               "#land-analysis dd",
               "custo real supera o valor de mercado"
             )

      view
      |> form("#land-form", land: %{individual_registration: "no", solar_orientation: "north"})
      |> render_change()

      assert has_element?(view, "#land-analysis dd", "Favorável — boa captação solar de inverno")
      assert has_element?(view, "#land-analysis dd", "sem matrícula individualizada")
      result = view |> form("#land-form", land: %{slope_percent: "30"}) |> render_submit()
      {:ok, show, _html} = follow_redirect(result, ctx.conn)

      assert has_element?(
               show,
               "#land-analysis dd",
               "Terreno inviável — declividade ilegal"
             )

      assert has_element?(
               show,
               "#land-analysis dt",
               "Percentual de custo de contenção/terraplenagem (sobre o custo base da obra)"
             )

      assert has_element?(show, "#land-analysis dd", "N/A — inviável")
      assert has_element?(show, "#land-applicability", "construção em terreno próprio")
    end
  end
end
