defmodule CasaEmDiaWeb.ProjectBudgetLive.BasisTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  setup :register_and_log_in_user

  describe "handle_event/3 - cálculo personalizado compartilhado" do
    test "base, reserva, terreno e cronograma usam os mesmos valores após salvar", %{
      conn: conn,
      user: user
    } do
      project =
        project_fixture(user, %{construction_standard: :high, available_capital: "900000"})

      land_fixture(user, project, %{acquisition_status: :paid})
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/budget")
      view |> form("#budget-form", budget: %{calculation_mode: "total"}) |> render_change()
      assert has_element?(view, "#budget-custom-amount")

      view
      |> form("#budget-form",
        budget: %{calculation_mode: "total", custom_amount: "720000", reserve_override: "15"}
      )
      |> render_change()

      assert has_element?(view, "#budget-save-status", "Salvo")
      assert has_element?(view, "#budget-subtotal", "R$720,000.00")
      assert has_element?(view, "#budget-total", "R$828,000.00")
      assert has_element?(view, "#budget-funding-total", "R$828,000.00")
      assert has_element?(view, "#budget-land-balance", "R$0.00")
      refute has_element?(view, "#budget-base")
      view |> form("#budget-form", budget: %{reserve_override: "-1"}) |> render_change()
      assert has_element?(view, "#budget-save-status", "não salvas")
      assert has_element?(view, "#budget-total", "R$828,000.00")
      view |> form("#budget-form", budget: %{reserve_override: "10"}) |> render_change()
      assert has_element?(view, "#budget-total", "R$792,000.00")
      result = view |> element("#budget-back-project") |> render_click()
      assert_redirect(view, ~p"/projects/#{project}")
      {:ok, dashboard, _} = follow_redirect(result, conn)
      assert has_element?(dashboard, "#budget-total", "R$792,000.00")

      {:ok, timeline, _} =
        live(conn, ~p"/planning-preview?project_id=#{project.id}&start_date=2026-11-01")

      assert has_element?(timeline, "#preview-total", "R$720,000.00")
      assert has_element?(timeline, "#preview-reserve", "R$72,000.00")
      assert has_element?(timeline, "#preview-grand-total", "R$792,000.00")
      assert has_element?(timeline, "#project-planning-notice", "orçamento do projeto")
      refute has_element?(timeline, "#preview-notice")
      {:ok, decision, _} = live(conn, ~p"/projects/#{project}/decision")
      assert has_element?(decision, "#construction-cost", "R$792,000.00")
      refute has_element?(decision, "#decision-has-land")
      assert has_element?(decision, "#decision-land-balance", "R$0.00")
      {:ok, reopened, _} = live(conn, ~p"/projects/#{project}/budget")
      assert has_element?(reopened, "#budget-custom-amount")
      reopened |> form("#budget-form", budget: %{calculation_mode: "per_m2"}) |> render_change()
      assert has_element?(reopened, "#budget-custom-unit-amount")

      reopened
      |> form("#budget-form", budget: %{calculation_mode: "per_m2", custom_unit_amount: "4000"})
      |> render_change()

      assert has_element?(reopened, "#budget-subtotal", "R$644,000.00")
      reopened |> form("#budget-form", budget: %{reserve_override: ""}) |> render_change()
      assert has_element?(reopened, "#budget-reserve-percent", "15%")

      reopened
      |> form("#budget-form", budget: %{calculation_mode: "reference"})
      |> render_change()

      assert has_element?(reopened, "#budget-base")
    end
  end

  describe "handle_event/3 - aquisição do terreno" do
    test "salva saldo na etapa Valores e mostra somente o restante nos recursos", %{
      conn: conn,
      user: user
    } do
      project = project_fixture(user)
      land_fixture(user, project)
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/land/edit?step=2")
      view |> form("#land-form", land: %{acquisition_status: "paying"}) |> render_change()
      assert has_element?(view, "#land-outstanding-balance")
      view |> form("#land-form", land: %{outstanding_balance: "120000"}) |> render_change()
      view |> form("#land-form") |> put_submitter("#navigate-4") |> render_submit()
      assert_patch(view, ~p"/projects/#{project}/land/edit?step=4")
      assert has_element?(view, "#step-revisao", "R$120,000.00")
      result = view |> form("#land-form") |> render_submit()
      assert_redirect(view, ~p"/projects/#{project}/land")
      {:ok, show, _} = follow_redirect(result, conn)
      assert has_element?(show, "dl", "Comprado, com saldo a pagar")
      {:ok, budget, _} = live(conn, ~p"/projects/#{project}/budget")
      assert has_element?(budget, "#budget-land-balance", "R$120,000.00")
      {:ok, decision, _} = live(conn, ~p"/projects/#{project}/decision")
      assert has_element?(decision, "#decision-land-balance", "R$120,000.00")
    end
  end
end
