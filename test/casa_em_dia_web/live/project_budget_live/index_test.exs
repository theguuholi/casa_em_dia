defmodule CasaEmDiaWeb.ProjectBudgetLive.IndexTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures

  describe "planning the real budget" do
    setup %{conn: conn} do
      user = user_fixture()
      %{conn: log_in_user(conn, user), project: project_fixture(user), user: user}
    end

    test "opens from project, shows source totals and saves adjustments through navigation", %{
      conn: conn,
      project: project
    } do
      {:ok, project_view, _} = live(conn, ~p"/projects/#{project}")

      {:ok, view, _} =
        project_view
        |> element("#project-budget")
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}/budget")

      assert has_element?(view, "#budget-title", "Orçamento real")
      assert has_element?(view, "#budget-total", to_string(Money.new(64_411_471)))
      assert has_element?(view, "#budget-reserve-percent", "13.5%")

      view
      |> form("#budget-form",
        budget: %{fee_per_m2: "100", foundation_percent: "7", legal_percent: "5"}
      )
      |> render_change()

      assert has_element?(view, "#budget-save-status", "Salvo")
      view |> form("#budget-form", budget: %{work_type: "renovation"}) |> render_change()
      view |> form("#budget-form", budget: %{property_age: "over_20"}) |> render_submit()
      assert has_element?(view, "#budget-reserve-percent", "22.5%")

      {:ok, decision, _} =
        view
        |> element("#budget-to-decision")
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}/decision")

      assert has_element?(decision, "#decision-title", "Decisão de caminho")

      {:ok, reopened, _} =
        decision
        |> element("#construction-budget-link")
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}/budget")

      assert has_element?(reopened, "#budget-reserve-percent", "22.5%")
      reopened |> form("#budget-form", budget: %{fee_per_m2: "-1"}) |> render_change()
      assert has_element?(reopened, "#budget-save-status", "não salvas")
      assert has_element?(reopened, "#budget-form p", "informe um valor")
    end

    test "capital distinguishes sufficient funds from a shortfall", %{conn: conn, user: user} do
      for {capital, copy} <- [{"800000", "suficiente"}, {"0", "Faltam"}] do
        project = project_fixture(user, %{available_capital: capital})
        {:ok, view, _} = live(conn, ~p"/projects/#{project}/budget")
        assert has_element?(view, "#budget-situation", copy)
      end
    end

    test "concurrent first saves expose the recovery message", %{conn: conn, project: project} do
      {:ok, first, _} = live(conn, ~p"/projects/#{project}/budget")
      {:ok, second, _} = live(conn, ~p"/projects/#{project}/budget")
      first |> form("#budget-form", budget: %{fee_per_m2: "100"}) |> render_change()
      second |> form("#budget-form", budget: %{fee_per_m2: "200"}) |> render_change()
      assert has_element?(second, "#budget-form [role=alert]", "recarregue")
    end
  end

  test "requires authentication and rejects foreign projects", %{conn: conn} do
    project = project_fixture(user_fixture())

    assert {:error, {:redirect, %{to: "/users/log_in"}}} =
             live(conn, ~p"/projects/#{project}/budget")

    conn = log_in_user(conn, user_fixture())
    assert_raise Ecto.NoResultsError, fn -> live(conn, ~p"/projects/#{project}/budget") end
  end
end
