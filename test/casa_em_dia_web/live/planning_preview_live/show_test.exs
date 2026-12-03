defmodule CasaEmDiaWeb.PlanningPreviewLive.ShowTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures

  setup %{conn: conn}, do: %{conn: log_in_user(conn, user_fixture())}

  describe "Revisão dos estados financeiros" do
    test "links alternam exemplos por URL sem sair da LiveView", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/planning-preview/stage")

      for {state, label, amount, content} <- [
            {"empty", "Sem gastos", "R$0.00", "#expenses-empty"},
            {"over-budget", "Acima do previsto", "R$36,000.00", "#stage-over-budget"},
            {"filled", "Com gastos", "R$12,000.00", "#expense-example"}
          ] do
        view |> element("#preview-state-#{state}", label) |> render_click()
        assert_patch(view, ~p"/planning-preview/stage?#{%{state: state}}")
        assert has_element?(view, "#preview-state-#{state}[aria-current='page']")
        assert has_element?(view, "#stage-actual", amount)
        assert has_element?(view, content)
        assert has_element?(view, "#stage-planned", "R$34,490.34")
      end
    end

    test "URL direta restaura estado e valor desconhecido usa o exemplo preenchido", %{conn: conn} do
      for {state, expected} <- [
            {"empty", "R$0.00"},
            {"over-budget", "R$36,000.00"},
            {"unknown", "R$12,000.00"}
          ] do
        {:ok, view, _html} = live(conn, ~p"/planning-preview/stage?#{%{state: state}}")
        assert has_element?(view, "#stage-actual", expected)
      end
    end
  end
end
