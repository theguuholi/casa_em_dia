defmodule CasaEmDiaWeb.PlanningPreviewLive.ShowTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures

  setup %{conn: conn}, do: %{conn: log_in_user(conn, user_fixture())}

  describe "Revisão dos estados financeiros" do
    test "mostra excesso automaticamente sem menu de estados", %{conn: conn} do
      {:ok, view, _} = live(conn, ~p"/planning-preview/stage?state=over-budget")
      refute has_element?(view, "nav[aria-label='Estados de demonstração']")
      assert has_element?(view, "#stage-over-budget[role='alert']", "R$1,509.66")
      assert has_element?(view, "#stage-over-budget", "Orçamento da etapa ultrapassado")
      assert has_element?(view, "#stage-actual", "R$36,000.00")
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
