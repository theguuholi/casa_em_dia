defmodule CasaEmDiaWeb.PlanningPreviewLive.ShowTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures

  setup %{conn: conn}, do: %{conn: log_in_user(conn, user_fixture())}

  describe "handle_params/3 - custos dos itens" do
    test "todas as etapas oferecem registro no item sem navegação para outro formulário", %{
      conn: conn
    } do
      for stage <- 2..7 do
        {:ok, view, _} = live(conn, ~p"/planning-preview/stage?#{%{stage: stage}}")
        assert has_element?(view, "#cost-item-#{stage}-1 details summary", "Registrar gasto")
        assert has_element?(view, "#cost-item-#{stage}-1 input[inputmode='decimal']")
        assert has_element?(view, "#cost-item-#{stage}-1 input[type='date']")
        assert has_element?(view, "#cost-item-#{stage}-1 button[disabled]", "Registrar gasto")
        assert has_element?(view, "#add-stage-item summary", "Adicionar item à etapa")
        refute has_element?(view, "#preview-new-expense, #preview-edit-expense")
      end
    end
  end

  describe "handle_params/3 - estados financeiros" do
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
