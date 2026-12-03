defmodule CasaEmDiaWeb.PlanningPreviewLive.IndexTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures

  describe "Checklist das etapas" do
    setup :register_and_log_in_user

    test "marcar e reabrir etapas atualiza status e contador sem alterar valores", %{conn: conn} do
      {:ok, view, _} = live(conn, ~p"/planning-preview?start_date=2027-10-31")
      assert has_element?(view, "#preview-completion-summary", "0 de 7")

      for id <- 1..7 do
        assert has_element?(view, "button#stage-complete-#{id}")
        assert has_element?(view, "#stage-complete-#{id}", "Concluir etapa")
      end

      view |> element("#stage-complete-1", "Concluir etapa") |> render_click()
      view |> element("#stage-complete-3", "Concluir etapa") |> render_click()

      assert has_element?(view, "#stage-complete-1[aria-pressed='true']")
      assert has_element?(view, "#stage-complete-1", "Concluída")
      assert has_element?(view, "#stage-complete-3", "Concluída")
      assert has_element?(view, "#stage-complete-2", "Concluir etapa")
      assert has_element?(view, "#preview-completion-summary", "2 de 7")
      assert has_element?(view, "#preview-total", "R$574,838.93")
      view |> form("#preview-calendar", calendar: %{start_date: "2028-02-29"}) |> render_change()
      assert has_element?(view, "#stage-complete-1", "Concluída")
      result = view |> element("#preview-stage-link") |> render_click()
      {:ok, stage, _} = follow_redirect(result, conn)
      result = stage |> element("#preview-back") |> render_click()
      {:ok, timeline, _} = follow_redirect(result, conn)
      assert has_element?(timeline, "#preview-completion-summary", "2 de 7")
      assert has_element?(timeline, "#calendar_start_date[value='2028-02-29']")

      timeline |> element("#stage-complete-1", "Concluída · Desfazer") |> render_click()

      assert has_element?(timeline, "#stage-complete-1", "Concluir etapa")
      refute has_element?(timeline, "#stage-complete-1[aria-pressed='true']")
      assert has_element?(timeline, "#preview-completion-summary", "1 de 7")
    end

    test "URL restaura todas as etapas concluídas e ignora IDs desconhecidos", %{conn: conn} do
      {:ok, view, _} = live(conn, ~p"/planning-preview?completed=1,2,3,4,5,6,7,7,999")
      assert has_element?(view, "#preview-completion-summary", "7 de 7")

      for id <- 1..7 do
        assert has_element?(view, "#stage-complete-#{id}", "Concluída")
        assert has_element?(view, "#stage-complete-#{id}[aria-pressed='true']")
      end
    end
  end

  describe "Prazo dos projetos e aprovações" do
    setup :register_and_log_in_user

    test "quatro meses deslocam a obra e redistribuem o custo sem perder conclusões", %{
      conn: conn
    } do
      {:ok, view, _} = live(conn, ~p"/planning-preview?start_date=2027-01-01&completed=3")
      view |> form("#project-duration-form", duration: %{project_months: "4"}) |> render_change()
      assert has_element?(view, "#duration_project_months option[value='4'][selected]")
      assert has_element?(view, "#preview-stage-1", "Jan 2027 – Abr 2027")
      assert has_element?(view, "#preview-stage-2", "Mai 2027 – Mai 2027")
      assert has_element?(view, "#preview-stage-7", "Fev 2028 – Fev 2028")
      assert has_element?(view, "#preview-stage-3 button[aria-pressed='true']")
      assert has_element?(view, "#preview-months > div:first-child dd", "R$8,622.59")
      assert has_element?(view, "#preview-months > div:nth-child(4) dd", "R$8,622.58")
      assert has_element?(view, "#parallel-june", "Agosto / 2027")
      assert has_element?(view, "#preview-total", "R$574,838.93")
      result = view |> element("#preview-stage-link") |> render_click()
      {:ok, stage, _} = follow_redirect(result, conn)
      assert has_element?(stage, "aside dl", "Abril / 2027")
      assert has_element?(stage, "aside dl dd", "R$8,622.58")
      result = stage |> element("#preview-back") |> render_click()
      {:ok, timeline, _} = follow_redirect(result, conn)
      assert has_element?(timeline, "#duration_project_months option[value='4'][selected]")

      timeline
      |> form("#project-duration-form", duration: %{project_months: "2"})
      |> render_change()

      assert has_element?(timeline, "#preview-stage-7", "Dez 2027 – Dez 2027")
    end

    test "prazo inválido na URL mantém o exemplo de dois meses", %{conn: conn} do
      for value <- ["0", "13", "abc"] do
        {:ok, view, _} = live(conn, ~p"/planning-preview?#{%{project_months: value}}")
        assert has_element?(view, "#duration_project_months option[value='2'][selected]")
      end
    end
  end

  describe "Calendário da timeline" do
    setup :register_and_log_in_user

    test "alterar início desloca etapas, meses e sobreposições ao atravessar o ano", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/planning-preview")
      assert has_element?(view, "#calendar_start_date[value='#{Date.utc_today()}']")
      view |> form("#preview-calendar", calendar: %{start_date: "2027-10-31"}) |> render_change()
      assert_patch(view, ~p"/planning-preview?start_date=2027-10-31")
      assert has_element?(view, "#preview-stage-1", "Out 2027 – Nov 2027")
      assert has_element?(view, "#preview-stage-7", "Set 2028 – Set 2028")
      assert has_element?(view, "#preview-months > div:first-child dt", "Out / 2027")
      assert has_element?(view, "#preview-months > div:last-child dt", "Set / 2028")
      assert has_element?(view, "#parallel-june dt", "Março / 2028")
      assert has_element?(view, "#parallel-july dt", "Abril / 2028")

      assert has_element?(
               view,
               "section[aria-label='Timeline de demonstração'] > p",
               "Novembro / 2028"
             )

      assert has_element?(view, "#preview-total", "R$574,838.93")
      result = view |> element("#preview-stage-link") |> render_click()

      {:ok, stage, _} =
        follow_redirect(result, conn, ~p"/planning-preview/stage?start_date=2027-10-31")

      assert has_element?(stage, "aside dl", "Outubro / 2027")
      stage |> element("#preview-state-empty") |> render_click()
      assert has_element?(stage, "#expenses-empty")
      result = stage |> element("#preview-back") |> render_click()

      {:ok, timeline, _} =
        follow_redirect(result, conn, ~p"/planning-preview?start_date=2027-10-31")

      assert has_element?(timeline, "#calendar_start_date[value='2027-10-31']")
    end

    test "datas inválidas mostram erro e mantêm o último calendário válido", %{conn: conn} do
      {:ok, view, _} = live(conn, ~p"/planning-preview?start_date=2028-02-29")
      view |> form("#preview-calendar", calendar: %{start_date: ""}) |> render_change()
      assert has_element?(view, "#preview-date-error", "Informe uma data válida")
      assert has_element?(view, "#preview-stage-1", "Fev 2028 – Mar 2028")
      view |> form("#preview-calendar", calendar: %{start_date: "2028-03-01"}) |> render_submit()
      assert_patch(view, ~p"/planning-preview?start_date=2028-03-01")
      refute has_element?(view, "#preview-date-error")
      {:ok, invalid, _} = live(conn, ~p"/planning-preview?start_date=inválida")
      assert has_element?(invalid, "#preview-date-error")
      {:ok, stage, _} = live(conn, ~p"/planning-preview/stage?start_date=inválida")
      assert has_element?(stage, "#stage-title", "Projetos e aprovações")
    end
  end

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
