defmodule CasaEmDiaWeb.PlanningPreviewLive.FormTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures

  describe "handle_params/3 - acesso aos formulários antigos" do
    test "endereços antigos continuam acessíveis e retornam à etapa sem salvar", %{conn: conn} do
      conn = log_in_user(conn, user_fixture())

      for {path, title} <- [
            {~p"/planning-preview/expenses/example/edit", "Editar lançamento"}
          ] do
        {:ok, expense, _html} = live(conn, path)
        assert has_element?(expense, "#expense-title", title)
        refute has_element?(expense, "#expense-save[disabled]")
        refute has_element?(expense, "form, [phx-submit], [phx-change], dialog")
        result = expense |> element("#expense-back", "Voltar à etapa") |> render_click()
        assert_redirect(expense, ~p"/planning-preview/stage")
        {:ok, stage, _html} = follow_redirect(result, conn, ~p"/planning-preview/stage")
        assert has_element?(stage, "#stage-actual", "R$12,000.00")
      end
    end

    test "edição antiga abre os pagamentos reais do projeto", %{conn: conn} do
      user = user_fixture()
      project = project_fixture(user)
      conn = log_in_user(conn, user)

      {:ok, view, _} =
        live(conn, ~p"/planning-preview/expenses/example/edit?project_id=#{project.id}")

      result = view |> element("#expense-projects a", "Ver pagamentos de") |> render_click()
      assert_redirect(view, ~p"/projects/#{project}/design-costs")
      {:ok, payments, _} = follow_redirect(result, conn, ~p"/projects/#{project}/design-costs")
      assert has_element?(payments, "#tab-architecture-payments")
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
