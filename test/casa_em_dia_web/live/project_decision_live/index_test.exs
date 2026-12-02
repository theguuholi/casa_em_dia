defmodule CasaEmDiaWeb.ProjectDecisionLive.IndexTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures
  import CasaEmDia.DecisionsFixtures

  describe "comparing paths for an owned project" do
    setup %{conn: conn} do
      user = user_fixture()
      project = project_fixture(user)
      %{conn: log_in_user(conn, user), user: user, project: project}
    end

    test "opens from the project with readonly sources and construction pending", %{
      conn: conn,
      project: project
    } do
      {:ok, project_view, _} = live(conn, ~p"/projects/#{project}")

      {:ok, view, _} =
        project_view
        |> element("#project-decision", "Decisão de caminho")
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}/decision")

      assert has_element?(view, "#decision-title", "Decisão de caminho")
      assert has_element?(view, "#recommendation-title", "Recomendação pendente")
      assert has_element?(view, "#construction-cost", "Informe se tem terreno")
      assert has_element?(view, "#construction-duration", "Aguardando cronograma")
      assert has_element?(view, "#reference-area[readonly][value='161.00']")
      assert has_element?(view, "#reference-land[readonly]")
      assert has_element?(view, "#land-reference-help", "Cadastre")
      assert has_element?(view, "#purchase-cost", "Não informado")
      assert has_element?(view, "#renovation-cost", "Informe se tem imóvel")
      assert has_element?(view, "#waiting-cost", "Não informado")
      assert has_element?(view, "#renovation-duration", "Não informado")

      {:ok, details, _} =
        view
        |> element("#back-project", project.name)
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}")

      assert has_element?(details, "#project-title", project.name)
    end

    test "autosaves valid values, calculates scenarios and restores them after navigation", %{
      conn: conn,
      project: project
    } do
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/decision")

      view
      |> form("#decision-form",
        decision: %{
          ready_price: "1800000",
          monthly_rent: "4300",
          has_property: "true",
          has_land: "false",
          tolerance: "low",
          management_time: "true",
          property_condition: "good"
        }
      )
      |> render_change()

      assert has_element?(view, "#decision-status", "Salvo")
      assert has_element?(view, "#purchase-cost", to_string(Money.new(187_200_000)))
      assert has_element?(view, "#renovation-cost", to_string(Money.new(64_883_000)))
      assert has_element?(view, "#waiting-cost", to_string(Money.new(5_160_000)))
      assert has_element?(view, "#recommendation-title", "Construir")
      assert has_element?(view, "article > #missing-land-price", "não inclui")

      {:ok, project_view, _} =
        view
        |> element("#back-project", project.name)
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}")

      {:ok, reopened, _} =
        project_view
        |> element("#project-decision")
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}/decision")

      assert has_element?(reopened, "#purchase-cost", to_string(Money.new(187_200_000)))

      reopened
      |> form("#decision-form", decision: %{has_property: "false", has_land: "true"})
      |> render_submit()

      assert has_element?(reopened, "#renovation-cost", "Não se aplica")
      assert has_element?(reopened, "#land-ownership-note", "não será somado")
    end

    test "invalid values stay visible while summary retains the last save", %{
      conn: conn,
      project: project
    } do
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/decision")
      view |> form("#decision-form", decision: %{ready_price: "100"}) |> render_change()
      view |> form("#decision-form", decision: %{ready_price: "-1"}) |> render_change()
      assert has_element?(view, "#decision-status", "não salvas")
      assert has_element?(view, "#decision-ready-price[value='#{Money.new(-100)}']")
      assert has_element?(view, "#decision-form p", "informe um valor")
      assert has_element?(view, "#purchase-cost", to_string(Money.new(10_400)))
      view |> form("#decision-form", decision: %{ready_price: "0"}) |> render_change()
      assert has_element?(view, "#decision-status", "Salvo")
      assert has_element?(view, "#purchase-cost", to_string(Money.new(0)))
    end

    test "source links show current land and room values after reopening", %{
      conn: conn,
      user: user,
      project: project
    } do
      land_fixture(user, project)
      update_sources_fixture(user, project)
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/decision")
      assert has_element?(view, "#reference-area[value='115.00']")
      assert has_element?(view, "#reference-land[value='#{Money.new(41_000_000)}']")
      assert has_element?(view, "#land-reference-help", "Terreno")

      {:ok, land, _} =
        view
        |> element("#edit-land-reference")
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}/land")

      assert has_element?(land, "h1")
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/decision")

      {:ok, rooms, _} =
        view
        |> element("#edit-area-reference")
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}/rooms")

      assert has_element?(rooms, "#rooms-title", "Ambientes")
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/decision")

      {:ok, edit, _} =
        view
        |> element("#edit-project-reference")
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}/edit")

      assert has_element?(edit, "#project-form")
    end

    test "two unsaved tabs explain how to recover from a simultaneous first save", %{
      conn: conn,
      project: project
    } do
      {:ok, first, _} = live(conn, ~p"/projects/#{project}/decision")
      {:ok, second, _} = live(conn, ~p"/projects/#{project}/decision")
      first |> form("#decision-form", decision: %{ready_price: "100"}) |> render_change()
      second |> form("#decision-form", decision: %{ready_price: "200"}) |> render_change()
      assert has_element?(second, "#decision-form [role='alert']", "recarregue a página")
      assert has_element?(first, "#purchase-cost", to_string(Money.new(10_400)))
    end

    test "stale tabs expose a conflict without replacing the saved comparison", %{
      conn: conn,
      user: user,
      project: project
    } do
      decision_fixture(user, project, %{ready_price: "100"})
      {:ok, first, _} = live(conn, ~p"/projects/#{project}/decision")
      {:ok, second, _} = live(conn, ~p"/projects/#{project}/decision")
      first |> form("#decision-form", decision: %{ready_price: "200"}) |> render_change()
      second |> form("#decision-form", decision: %{ready_price: "300"}) |> render_change()
      assert has_element?(second, "#decision-form [role='alert']", "outra aba")
      assert has_element?(second, "#decision-status", "não salvas")
      assert has_element?(first, "#purchase-cost", to_string(Money.new(20_800)))
    end
  end

  describe "access to path decisions" do
    test "requires authentication and rejects foreign and missing projects", %{conn: conn} do
      project = project_fixture(user_fixture())

      assert {:error, {:redirect, %{to: "/users/log_in"}}} =
               live(conn, ~p"/projects/#{project}/decision")

      conn = log_in_user(conn, user_fixture())

      for id <- [project.id, Ecto.UUID.generate(), "invalid"] do
        assert_raise Ecto.NoResultsError, fn -> live(conn, ~p"/projects/#{id}/decision") end
      end
    end
  end
end
