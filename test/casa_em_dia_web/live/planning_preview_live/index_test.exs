defmodule CasaEmDiaWeb.PlanningPreviewLive.IndexTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures

  describe "Checklist das etapas" do
    setup :register_and_log_in_user

    test "abrir a etapa e marcar seus itens preenche o círculo; desmarcar reabre", %{conn: conn} do
      {:ok, timeline, _} = live(conn, ~p"/planning-preview?start_date=2027-10-31")
      refute has_element?(timeline, "input[type='checkbox']")
      assert has_element?(timeline, "#stage-ring-1[stroke-dasharray='0.0 100']")
      result = timeline |> element("#preview-stage-link", "Consultar etapa") |> render_click()
      assert_redirect(timeline, ~p"/planning-preview/stage?start_date=2027-10-31")
      {:ok, view, _} = follow_redirect(result, conn)
      assert has_element?(view, "#stage-title", "Projetos e aprovações")
      view |> form("#stage-checklist-form-1", checklist: %{"1-1" => "true"}) |> render_change()
      assert has_element?(view, "#stage-checklist-progress", "Em andamento · 1/4")
      result = view |> element("#preview-back") |> render_click()
      {:ok, timeline, _} = follow_redirect(result, conn)
      assert has_element?(timeline, "#stage-ring-1[stroke-dasharray='25.0 100']")
      result = timeline |> element("#preview-stage-link") |> render_click()
      {:ok, view, _} = follow_redirect(result, conn)

      view
      |> form("#stage-checklist-form-1",
        checklist: %{"1-1" => "true", "1-2" => "true", "1-3" => "true", "1-4" => "true"}
      )
      |> render_change()

      assert has_element?(view, "#stage-checklist-progress", "Concluída · 4/4")
      result = view |> element("#preview-back") |> render_click()
      {:ok, timeline, _} = follow_redirect(result, conn)
      assert has_element?(timeline, "#stage-ring-1[stroke-dasharray='100.0 100']")
      assert has_element?(timeline, "#preview-completion-summary", "1 de 7")

      assert has_element?(
               timeline,
               "#stage-circle-1[aria-label='4 de 4 itens concluídos: Projetos e aprovações']"
             )

      result = timeline |> element("#preview-stage-link") |> render_click()
      {:ok, view, _} = follow_redirect(result, conn)
      view |> form("#stage-checklist-form-1", checklist: %{"1-4" => "false"}) |> render_change()
      result = view |> element("#preview-back") |> render_click()
      {:ok, timeline, _} = follow_redirect(result, conn)
      assert has_element?(timeline, "#stage-ring-1[stroke-dasharray='75.0 100']")
      assert has_element?(timeline, "#stage-status-1", "Em andamento")
      assert has_element?(timeline, "#calendar_start_date[value='2027-10-31']")
    end

    test "cada etapa abre seu próprio checklist e preserva itens das outras", %{conn: conn} do
      for id <- 2..7 do
        {:ok, timeline, _} = live(conn, ~p"/planning-preview?checked=1-1")

        result =
          timeline |> element("#preview-stage-link-#{id}", "Consultar etapa") |> render_click()

        assert_redirect(
          timeline,
          ~p"/planning-preview/stage?#{%{"checked" => "1-1", "stage" => id}}"
        )

        {:ok, stage, _} = follow_redirect(result, conn)
        assert has_element?(stage, "#stage-checklist-form-#{id}")
        refute has_element?(stage, "#checklist-1-1, #preview-new-expense")

        stage
        |> form("#stage-checklist-form-#{id}",
          checklist: %{"#{id}-1" => "true", "#{id}-2" => "true", "#{id}-3" => "true"}
        )
        |> render_change()

        assert has_element?(stage, "#stage-checklist-progress", "Concluída · 3/3")
        result = stage |> element("#preview-back") |> render_click()
        {:ok, timeline, _} = follow_redirect(result, conn)
        assert has_element?(timeline, "#stage-status-#{id}", "Concluída")
        assert has_element?(timeline, "#stage-ring-1[stroke-dasharray='25.0 100']")
      end
    end

    test "URL restaura todos os checklists e ignora IDs desconhecidos", %{conn: conn} do
      items =
        ["1-1", "1-2", "1-3", "1-4"] ++ for(stage <- 2..7, item <- 1..3, do: "#{stage}-#{item}")

      {:ok, view, _} =
        live(conn, ~p"/planning-preview?#{%{checked: Enum.join(items ++ ["1-1", "999"], ",")}}")

      assert has_element?(view, "#preview-completion-summary", "7 de 7")
      for id <- 1..7, do: assert(has_element?(view, "#stage-status-#{id}", "Concluída"))

      for id <- 1..7,
          do: assert(has_element?(view, "#stage-ring-#{id}[stroke-dasharray='100.0 100']"))
    end
  end

  describe "Projetos em paralelo com a obra" do
    setup :register_and_log_in_user

    test "projetos duram quatro meses sem seletor e sobrepõem as frentes liberadas", %{conn: conn} do
      {:ok, view, _} =
        live(
          conn,
          ~p"/planning-preview?start_date=2027-01-01&checked=3-1,3-2,3-3&project_months=2"
        )

      refute has_element?(view, "#project-duration-form, select")
      assert has_element?(view, "#preview-stage-1", "Jan 2027 – Abr 2027")
      assert has_element?(view, "#preview-stage-2", "Mar 2027 – Mar 2027")
      assert has_element?(view, "#preview-stage-7", "Nov 2027 – Dez 2027")
      assert has_element?(view, "#stage-status-3", "Concluída")
      assert has_element?(view, "#stage-overlaps-1", "Fundação e infraestrutura")
      assert has_element?(view, "#preview-total", "R$574,838.93")
      result = view |> element("#preview-stage-link") |> render_click()
      {:ok, stage, _} = follow_redirect(result, conn)
      assert has_element?(stage, "aside dl", "Abril / 2027")
      assert has_element?(stage, "aside dl dd", "R$8,622.58")
      refute has_element?(stage, "aside dl dd", "R$66,106.47")
      result = stage |> element("#preview-back") |> render_click()
      {:ok, timeline, _} = follow_redirect(result, conn)
      assert has_element?(timeline, "#preview-stage-1", "Jan 2027 – Abr 2027")
    end
  end

  describe "Calendário da timeline" do
    setup :register_and_log_in_user

    test "alterar início desloca etapas, meses e sobreposições ao atravessar o ano", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/planning-preview")
      assert has_element?(view, "#calendar_start_date[value='#{Date.utc_today()}']")
      view |> form("#preview-calendar", calendar: %{start_date: "2027-10-31"}) |> render_change()
      assert_patch(view, ~p"/planning-preview?start_date=2027-10-31")
      assert has_element?(view, "#preview-stage-1", "Out 2027 – Jan 2028")
      assert has_element?(view, "#preview-stage-7", "Ago 2028 – Set 2028")
      assert has_element?(view, "#preview-stage-6", "Mai 2028 – Ago 2028")

      assert has_element?(
               view,
               "#stage-overlaps-5",
               "Acabamentos, esquadrias e pintura · Mai 2028"
             )

      assert has_element?(
               view,
               "#stage-overlaps-7",
               "Acabamentos, esquadrias e pintura · Ago 2028"
             )

      assert has_element?(view, "#stage-overlaps-3", "Instalações · Mar 2028")

      assert has_element?(
               view,
               "#stage-overlaps-4",
               "Reboco, contrapiso e impermeabilização · Abr 2028"
             )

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
      assert has_element?(view, "#preview-stage-1", "Fev 2028 – Mai 2028")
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
