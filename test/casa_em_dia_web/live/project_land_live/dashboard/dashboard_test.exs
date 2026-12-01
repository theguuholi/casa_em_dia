defmodule CasaEmDiaWeb.ProjectLandLive.DashboardTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  describe "render/1 — diagnosis preview" do
    setup :register_and_log_in_user
    setup %{user: user}, do: %{project: project_fixture(user)}

    test "given valid inputs, when the form changes, then the dashboard displays the worksheet results",
         ctx do
      land_fixture(ctx.user, ctx.project)
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/edit?etapa=valores")

      view
      |> form("#land-form", land: %{asking_price: "300000", market_reference_price: "320000"})
      |> render_change()

      assert has_element?(view, "#diagnosis-mode", "Em edição")
      assert has_element?(view, "#land-total", "R$300,000.00")
      assert has_element?(view, "#land-difference", "R$20,000.00")
      assert has_element?(view, "#diagnosis-details dl dd", "6,3%")
      assert has_element?(view, "#land-slope", "Baixo")
      assert has_element?(view, "#land-solar", "Neutro")
      refute has_element?(view, "#analysis-pending")
    end

    test "given a valid preview, when an input becomes invalid, then stale results disappear",
         ctx do
      land_fixture(ctx.user, ctx.project)
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/edit?etapa=valores")

      view |> form("#land-form", land: %{asking_price: "abc"}) |> render_change()

      assert has_element?(view, "#analysis-pending")
      assert has_element?(view, "#land-status", "Diagnóstico pendente")
      refute has_element?(view, "#diagnosis-details dl dd")
      refute has_element?(view, "#land-total", "R$300,000.00")
    end
  end

  describe "render/1 — saved diagnosis" do
    setup :register_and_log_in_user

    test "given a saved dossier, when opening it, then the dashboard identifies saved results", %{
      conn: conn,
      user: user
    } do
      project = project_fixture(user)
      land_fixture(user, project)

      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land")

      assert has_element?(view, "#diagnosis-mode", "Diagnóstico salvo")
      assert has_element?(view, "#land-total", "R$300,000.00")
      assert has_element?(view, "#land-applicability", "construção em terreno próprio")
    end
  end
end
