defmodule CasaEmDiaWeb.PlanningPreviewLive.FormTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures

  describe "Registro e edição somente visuais" do
    test "links abrem as páginas de novo e edição e retornam sem salvar", %{conn: conn} do
      conn = log_in_user(conn, user_fixture())

      for {id, label, path, title} <- [
            {"preview-new-expense", "Visualizar registro de gasto",
             ~p"/planning-preview/expenses/new", "Registrar gasto"},
            {"preview-edit-expense", "Visualizar edição do lançamento",
             ~p"/planning-preview/expenses/example/edit", "Editar lançamento"}
          ] do
        {:ok, view, _html} = live(conn, ~p"/planning-preview/stage")
        result = view |> element("##{id}", label) |> render_click()
        assert_redirect(view, path)
        {:ok, expense, _html} = follow_redirect(result, conn, path)
        assert has_element?(expense, "#expense-title", title)
        assert has_element?(expense, "#expense-save[disabled]")
        refute has_element?(expense, "form, [phx-submit], [phx-change], dialog")
        result = expense |> element("#expense-cancel", "Voltar sem salvar") |> render_click()
        assert_redirect(expense, ~p"/planning-preview/stage")
        {:ok, stage, _html} = follow_redirect(result, conn, ~p"/planning-preview/stage")
        assert has_element?(stage, "#stage-actual", "R$12,000.00")
      end
    end

    test "link superior retorna da edição à etapa", %{conn: conn} do
      conn = log_in_user(conn, user_fixture())
      {:ok, view, _html} = live(conn, ~p"/planning-preview/expenses/example/edit")
      result = view |> element("#expense-back", "Voltar à etapa") |> render_click()
      assert_redirect(view, ~p"/planning-preview/stage")
      {:ok, stage, _html} = follow_redirect(result, conn, ~p"/planning-preview/stage")
      assert has_element?(stage, "#stage-title", "Projetos e aprovações")
    end
  end
end
