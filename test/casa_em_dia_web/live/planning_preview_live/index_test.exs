defmodule CasaEmDiaWeb.PlanningPreviewLive.IndexTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures

  describe "Acesso e navegação na prévia" do
    test "visitantes precisam entrar antes de acessar qualquer tela", %{conn: conn} do
      for path <- [
            ~p"/planning-preview",
            ~p"/planning-preview/stage",
            ~p"/planning-preview/expenses/new",
            ~p"/planning-preview/expenses/example/edit"
          ] do
        assert {:error, {:redirect, %{to: "/users/log_in"}}} = live(conn, path)
      end
    end

    test "usuário sem projetos abre a timeline e navega para a etapa", %{conn: conn} do
      conn = log_in_user(conn, user_fixture())
      {:ok, view, _html} = live(conn, ~p"/planning-preview")
      assert has_element?(view, "#planning-title", "Planejamento da obra")
      assert has_element?(view, "#preview-notice", "demonstração")
      result = view |> element("#preview-stage-link", "Consultar etapa") |> render_click()
      assert_redirect(view, ~p"/planning-preview/stage")
      {:ok, stage, _html} = follow_redirect(result, conn, ~p"/planning-preview/stage")
      assert has_element?(stage, "#stage-title", "Projetos e aprovações")
      result = stage |> element("#preview-back", "Voltar ao cronograma") |> render_click()
      assert_redirect(stage, ~p"/planning-preview")
      {:ok, timeline, _html} = follow_redirect(result, conn, ~p"/planning-preview")
      assert has_element?(timeline, "#preview-total", "R$574,838.93")
      result = timeline |> element("#preview-projects", "Meus projetos") |> render_click()
      assert_redirect(timeline, ~p"/projects")
      {:ok, projects, _html} = follow_redirect(result, conn, ~p"/projects")
      assert has_element?(projects, "h1", "Meus projetos")
    end
  end
end
