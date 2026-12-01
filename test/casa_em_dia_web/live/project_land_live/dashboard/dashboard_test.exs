defmodule CasaEmDiaWeb.ProjectLandLive.DashboardTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  describe "Prévia do diagnóstico" do
    setup :register_and_log_in_user
    setup %{user: user}, do: %{project: project_fixture(user)}

    test "ao alterar valores válidos, vejo os resultados da planilha no dashboard",
         %{conn: conn, project: project, user: user} do
      land_fixture(user, project)
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/edit?step=2")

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

    test "ao digitar um valor inválido, o diagnóstico anterior deixa de aparecer",
         %{conn: conn, project: project, user: user} do
      land_fixture(user, project)
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/edit?step=2")

      view
      |> form("#land-form", land: %{asking_price: "abc"})
      |> render_change()

      assert has_element?(view, "#analysis-pending")
      assert has_element?(view, "#land-status", "Diagnóstico pendente")
      refute has_element?(view, "#diagnosis-details dl dd")
      refute has_element?(view, "#land-total", "R$300,000.00")
    end
  end

  describe "Diagnóstico salvo" do
    setup :register_and_log_in_user

    test "ao consultar o terreno, identifico os resultados como salvos", %{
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
