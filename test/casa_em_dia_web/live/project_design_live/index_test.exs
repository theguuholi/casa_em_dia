defmodule CasaEmDiaWeb.ProjectDesignLive.IndexTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures

  describe "Registro dos pagamentos de projetos e aprovações" do
    setup :register_and_log_in_user

    test "volta da etapa ao cronograma mantendo o mês selecionado", %{conn: conn, user: user} do
      project = project_fixture(user)
      params = %{"project_id" => project.id, "selected" => "1", "start_date" => "2026-11-01"}
      {:ok, timeline, _} = live(conn, ~p"/planning-preview?#{params}")
      result = timeline |> element("#preview-stage-link") |> render_click()
      assert_redirect(timeline, ~p"/projects/#{project}/design-costs?start_date=2026-11-01")
      {:ok, stage, _} = follow_redirect(result, conn)
      result = stage |> element("#design-back", "Voltar ao cronograma") |> render_click()
      assert_redirect(stage, ~p"/planning-preview?#{params}")
      {:ok, timeline, _} = follow_redirect(result, conn)
      assert has_element?(timeline, "#planning-title", "Planejamento da obra")
      assert has_element?(timeline, "input[name='calendar[start_date]'][value='2026-11']")
    end

    test "checklists por disciplina concluem a etapa e permitem reabertura", %{
      conn: conn,
      user: user
    } do
      project = project_fixture(user)
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/design-costs")
      assert has_element?(view, "#design-progress", "0/6")

      for {key, count} <- [
            {"architecture", 5},
            {"structural", 5},
            {"electrical", 4},
            {"plumbing", 4},
            {"coordination", 4},
            {"approvals", 4}
          ] do
        open_tab(view, key, "delivery")
        values = Map.new(1..count, &{to_string(&1), "true"})
        view |> form("#delivery-form-#{key}", review: values) |> render_change()
        assert has_element?(view, "#status-#{key}", "Concluído")
      end

      assert has_element?(view, "#design-progress", "Etapa concluída · 6/6")
      refute has_element?(view, "#design-next")
      assert has_element?(view, "#design-actual", "R$0.00")
      {:ok, reloaded, _} = live(conn, ~p"/projects/#{project}/design-costs")
      assert has_element?(reloaded, "#design-progress", "6/6")
      assert has_element?(reloaded, "#delivery-architecture-1[checked]")
      {:ok, timeline, _} = live(conn, ~p"/planning-preview?project_id=#{project.id}")
      assert has_element?(timeline, "#stage-status-1", "Concluída")

      reloaded
      |> form("#delivery-form-architecture",
        review: %{"1" => "false", "2" => "true", "3" => "true", "4" => "true", "5" => "true"}
      )
      |> render_change()

      assert has_element?(reloaded, "#design-progress", "5/6")
      assert has_element?(reloaded, "#design-next", "Plantas, cortes e fachadas")
    end

    test "previsões iniciais permanecem separadas dos pagamentos", %{conn: conn, user: user} do
      project = project_fixture(user)
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/design-costs")

      for {key, amount} <- [
            {"structural", "R$6,500.00"},
            {"electrical", "R$3,200.00"},
            {"plumbing", "R$2,800.00"},
            {"coordination", "R$2,500.00"},
            {"approvals", "R$6,442.34"}
          ] do
        assert has_element?(view, "#planned-#{key}", amount)
        assert has_element?(view, "#actual-#{key}", "R$0.00")
        open_tab(view, key, "delivery")
        assert has_element?(view, "#item-#{key}", "Estimativa inicial")
      end

      view
      |> payment_form("#payment-form-structural",
        expense: %{amount: "7000.00", paid_on: "2026-12-04", description: "Projeto estrutural"}
      )
      |> render_submit()

      assert has_element?(view, "#planned-structural", "R$6,500.00")
      assert has_element?(view, "#actual-structural", "R$7,000.00")
      assert has_element?(view, "#excess-structural", "R$500.00")
    end

    test "duas abas não sobrescrevem silenciosamente o mesmo pagamento", %{conn: conn, user: user} do
      project = project_fixture(user)
      {:ok, first, _} = live(conn, ~p"/projects/#{project}/design-costs")

      first
      |> payment_form("#payment-form-architecture",
        expense: %{amount: "100", paid_on: "2026-12-04", description: "Entrada"}
      )
      |> render_submit()

      {:ok, second, _} = live(conn, ~p"/projects/#{project}/design-costs")
      open_tab(second, "architecture", "payments")
      first |> element("#history-architecture a", "Editar lançamento") |> render_click()
      second |> element("#history-architecture a", "Editar lançamento") |> render_click()

      first
      |> form("#edit-expense-form",
        expense: %{amount: "250", paid_on: "2026-12-04", description: "Corrigido"}
      )
      |> render_submit()

      second
      |> form("#edit-expense-form",
        expense: %{amount: "500", paid_on: "2026-12-04", description: "Antigo"}
      )
      |> render_submit()

      assert has_element?(second, "#edit-expense-form [role='alert']", "outra aba")
      second |> element("#cancel-edit-expense") |> render_click()
      second |> element("#history-architecture a", "Editar lançamento") |> render_click()
      assert has_element?(second, "#edit-expense-amount[value='R$250.00']")
      {:ok, reloaded, _} = live(conn, ~p"/projects/#{project}/design-costs")
      assert has_element?(reloaded, "#design-actual", "R$250.00")
      open_tab(reloaded, "architecture", "payments")
      assert has_element?(reloaded, "#history-architecture", "Corrigido")
    end

    test "edita pagamento no histórico e mantém os totais após recarregar", %{
      conn: conn,
      user: user
    } do
      project = project_fixture(user)
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/design-costs")

      view
      |> payment_form("#payment-form-architecture",
        expense: %{amount: "20000.00", paid_on: "2026-12-04", description: "Entrada"}
      )
      |> render_submit()

      assert has_element?(view, "#excess-architecture")
      view |> element("#history-architecture a", "Editar lançamento") |> render_click()
      assert has_element?(view, "#edit-expense-amount[value='R$20,000.00']")

      view
      |> form("#edit-expense-form",
        expense: %{amount: "1500.50", paid_on: "2026-12-03", description: "Entrada corrigida"}
      )
      |> render_submit()

      assert has_element?(view, "#design-actual", "R$1,500.50")
      refute has_element?(view, "#history-architecture li:nth-child(2)")
      assert has_element?(view, "#history-architecture", "Entrada corrigida")
      assert has_element?(view, "#history-architecture time[datetime='2026-12-03']")
      refute has_element?(view, "#edit-expense-form, #excess-architecture")
      {:ok, reloaded, _} = live(conn, ~p"/projects/#{project}/design-costs")
      assert has_element?(reloaded, "#actual-architecture", "R$1,500.50")
      open_tab(reloaded, "architecture", "payments")
      assert has_element?(reloaded, "#history-architecture", "Entrada corrigida")
    end

    test "edição inválida preserva valor salvo e cancelar descarta alterações", %{
      conn: conn,
      user: user
    } do
      project = project_fixture(user)
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/design-costs")

      view
      |> payment_form("#payment-form-structural",
        expense: %{amount: "100", paid_on: "2026-12-04", description: "Entrada"}
      )
      |> render_submit()

      view |> element("#history-structural a", "Editar lançamento") |> render_click()

      view
      |> form("#edit-expense-form", expense: %{amount: "10,50", paid_on: "", description: ""})
      |> render_submit()

      assert has_element?(view, "#edit-expense-form [role='alert']")
      assert has_element?(view, "#edit-expense-amount[value='10,50']")
      assert has_element?(view, "#design-actual", "R$100.00")
      view |> element("#cancel-edit-expense", "Cancelar") |> render_click()
      refute has_element?(view, "#edit-expense-form")
      assert has_element?(view, "#history-structural", "Entrada")
    end

    test "prévia antiga oferece acesso ao cadastro sem botão desabilitado", %{
      conn: conn,
      user: user
    } do
      project = project_fixture(user)
      {:ok, preview, _} = live(conn, ~p"/planning-preview/stage")
      refute has_element?(preview, "#new-payment-1-1 button[disabled]")
      refute has_element?(preview, "#new-payment-1-1 input")
      result = preview |> element("#new-payment-1-1 a", project.name) |> render_click()
      assert_redirect(preview, ~p"/projects/#{project}/design-costs")
      {:ok, view, _} = follow_redirect(result, conn)

      open_tab(view, "architecture", "payments")

      assert has_element?(
               view,
               "#payment-form-architecture button[type='submit']:not([disabled])"
             )
    end

    test "formulário antigo de novo gasto leva ao cadastro do projeto", %{conn: conn, user: user} do
      project = project_fixture(user)
      {:ok, legacy, _} = live(conn, ~p"/planning-preview/expenses/new")
      refute has_element?(legacy, "button[disabled], input, textarea")
      result = legacy |> element("#expense-projects a", project.name) |> render_click()
      assert_redirect(legacy, ~p"/projects/#{project}/design-costs")
      {:ok, view, _} = follow_redirect(result, conn)
      open_tab(view, "architecture", "payments")
      assert has_element?(view, "#save-architecture:not([disabled])")

      {:ok, scoped, _} =
        live(conn, ~p"/planning-preview/expenses/new?#{%{project_id: project.id}}")

      assert has_element?(
               scoped,
               "#expense-projects a[href='/projects/#{project.id}/design-costs']"
             )
    end

    test "prévia com projeto oferece somente o cadastro desse projeto", %{conn: conn, user: user} do
      project = project_fixture(user)
      other = project_fixture(user, %{name: "Outro projeto"})
      {:ok, preview, _} = live(conn, ~p"/planning-preview/stage?#{%{project_id: project.id}}")

      assert has_element?(
               preview,
               "#new-payment-1-1 a[href='/projects/#{project.id}/design-costs']"
             )

      refute has_element?(
               preview,
               "#new-payment-1-1 a[href='/projects/#{other.id}/design-costs']"
             )
    end

    test "registrar pagamento vincula ao item e preserva histórico ao recarregar", %{
      conn: conn,
      user: user
    } do
      project = project_fixture(user)
      {:ok, dashboard, _} = live(conn, ~p"/projects/#{project}")

      result =
        dashboard |> element("#project-design-costs", "Projetos e aprovações") |> render_click()

      assert_redirect(dashboard, ~p"/projects/#{project}/design-costs")
      {:ok, view, _} = follow_redirect(result, conn)
      assert has_element?(view, "#design-title", "Projetos e aprovações")

      view
      |> payment_form("#payment-form-architecture",
        expense: %{amount: "2000.00", paid_on: "2026-12-04", description: "Entrada do executivo"}
      )
      |> render_submit()

      assert has_element?(view, "#item-architecture", "R$2,000.00")
      assert has_element?(view, "#history-architecture", "Entrada do executivo")
      refute has_element?(view, "#history-structural")
      {:ok, reloaded, _} = live(conn, ~p"/projects/#{project}/design-costs")
      open_tab(reloaded, "architecture", "payments")
      assert has_element?(reloaded, "#history-architecture", "Entrada do executivo")
      assert has_element?(reloaded, "#design-actual", "R$2,000.00")
      refute has_element?(reloaded, "#payment-form-architecture input[disabled]")
    end

    test "abre pelo cronograma e usa honorários atuais sem alterar pagamentos", %{
      conn: conn,
      user: user
    } do
      project = project_fixture(user)
      {:ok, dashboard, _} = live(conn, ~p"/projects/#{project}")
      result = dashboard |> element("#project-planning-preview") |> render_click()
      assert_redirect(dashboard, ~p"/planning-preview?#{%{project_id: project.id}}")
      {:ok, timeline, _} = follow_redirect(result, conn)

      assert has_element?(
               timeline,
               "#preview-stage-link[href='/projects/#{project.id}/design-costs']"
             )

      result = timeline |> element("#preview-selected-link", "Registrar gastos") |> render_click()
      assert_redirect(timeline, ~p"/projects/#{project}/design-costs")
      {:ok, view, _} = follow_redirect(result, conn)

      view
      |> payment_form("#payment-form-architecture",
        expense: %{amount: "15000", paid_on: "2026-12-04", description: "Projeto executivo"}
      )
      |> render_submit()

      assert has_element?(view, "#excess-architecture[role='alert']")
      result = view |> element("#design-budget-link") |> render_click()
      assert_redirect(view, ~p"/projects/#{project}/budget")
      {:ok, budget, _} = follow_redirect(result, conn)
      budget |> form("#budget-form", budget: %{fee_per_m2: "200"}) |> render_change()
      assert has_element?(budget, "#budget-save-status", "Salvo")
      {:ok, reloaded, _} = live(conn, ~p"/projects/#{project}/design-costs")
      assert has_element?(reloaded, "#design-reference", "R$32,200.00")
      assert has_element?(reloaded, "#design-planned", "R$53,642.34")
      assert has_element?(reloaded, "#design-actual", "R$15,000.00")
      refute has_element?(reloaded, "#excess-architecture")
      result = reloaded |> element("#design-back", "Voltar ao cronograma") |> render_click()

      assert_redirect(
        reloaded,
        ~p"/planning-preview?#{%{"project_id" => project.id, "selected" => "1"}}"
      )

      {:ok, timeline, _} = follow_redirect(result, conn)
      assert has_element?(timeline, "#planning-title", "Planejamento da obra")
    end

    test "seis itens e outro projeto mantêm históricos independentes", %{conn: conn, user: user} do
      project = project_fixture(user)
      other = project_fixture(user, %{name: "Outra casa"})
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/design-costs")

      for item <- ~w(architecture structural electrical plumbing coordination approvals) do
        view
        |> payment_form("#payment-form-#{item}",
          expense: %{amount: "10.01", paid_on: "2026-12-04", description: "Pagamento #{item}"}
        )
        |> render_submit()

        assert has_element?(view, "#history-#{item}", "Pagamento #{item}")
        assert has_element?(view, "#actual-#{item}", "R$10.01")
      end

      assert has_element?(view, "#design-actual", "R$60.06")
      assert has_element?(view, "#design-planned", "R$34,322.34")
      {:ok, other_view, _} = live(conn, ~p"/projects/#{other}/design-costs")
      assert has_element?(other_view, "#design-actual", "R$0.00")
      refute has_element?(other_view, "[id^='history-']")
    end

    test "dados inválidos não criam gasto e mantêm os campos para correção", %{
      conn: conn,
      user: user
    } do
      project = project_fixture(user)
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/design-costs")

      view
      |> payment_form("#payment-form-structural",
        expense: %{amount: "0", paid_on: "", description: ""}
      )
      |> render_submit()

      assert has_element?(view, "#payment-form-structural [role='alert']")
      refute has_element?(view, "#history-structural")
      assert has_element?(view, "#design-actual", "R$0.00")

      view
      |> payment_form("#payment-form-structural",
        expense: %{amount: "10,50", paid_on: "2026-12-04", description: "Parcela"}
      )
      |> render_submit()

      assert has_element?(view, "#payment-form-structural", "use ponto para os centavos")
      assert has_element?(view, "#amount-structural[value='10,50']")
      refute has_element?(view, "#history-structural")
    end
  end

  describe "Navegação por URL e contratação" do
    setup :register_and_log_in_user

    test "abas, expansão e recolhimento são reconstruídos pela URL", %{conn: conn, user: user} do
      project = project_fixture(user)
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/design-costs?start_date=2026-11-01")
      assert has_element?(view, "#toggle-architecture[aria-expanded='true']")
      view |> element("#tab-architecture-before", "Antes de contratar") |> render_click()

      path =
        ~p"/projects/#{project}/design-costs?#{%{"item" => "architecture", "start_date" => "2026-11-01", "tab" => "before"}}"

      assert_patch(view, path)
      assert has_element?(view, "#agreement-form-architecture")
      {:ok, reload, _} = live(conn, path)
      assert has_element?(reload, "#tab-architecture-before[aria-current='page']")
      reload |> element("#toggle-architecture", "Recolher") |> render_click()

      closed =
        ~p"/projects/#{project}/design-costs?#{%{"item" => "none", "start_date" => "2026-11-01", "tab" => "before"}}"

      assert_patch(reload, closed)
      refute has_element?(reload, "[id^='panel-']")
      {:ok, closed_view, _} = live(conn, closed)
      refute has_element?(closed_view, "[id^='panel-']")
      closed_view |> element("#toggle-structural", "Abrir") |> render_click()

      assert_patch(
        closed_view,
        ~p"/projects/#{project}/design-costs?#{%{"item" => "structural", "start_date" => "2026-11-01", "tab" => "before"}}"
      )

      assert has_element?(closed_view, "#agreement-form-structural")
      refute has_element?(closed_view, "#panel-architecture")

      {:ok, invalid, _} =
        live(conn, ~p"/projects/#{project}/design-costs?item=unknown&tab=unknown")

      assert has_element?(invalid, "#delivery-architecture")
    end

    test "contratação, verificações e entrega ficam separados dos pagamentos", %{
      conn: conn,
      user: user
    } do
      project = project_fixture(user)
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/design-costs")
      view |> element("#agreement-link-architecture", "Editar contratação") |> render_click()
      assert_patch(view, ~p"/projects/#{project}/design-costs?item=architecture&tab=before")
      assert has_element?(view, "#before-form-architecture")
      view |> form("#before-form-architecture", review: %{"scope" => "true"}) |> render_change()
      assert has_element?(view, "#before-architecture-scope[checked]")

      view
      |> form("#agreement-form-architecture",
        agreement: %{
          responsible: "Ana",
          due_on: "2026-12-20",
          contracted: "26000.00",
          notes: "Executivo, duas revisões"
        }
      )
      |> render_submit()

      assert has_element?(view, "#design-contracted", "R$26,000.00")
      assert has_element?(view, "#design-actual", "R$0.00")
      assert has_element?(view, "#design-progress", "0/6")
      open_tab(view, "architecture", "delivery")
      assert has_element?(view, "#delivery-architecture aside", "Ana")
      assert has_element?(view, "#delivery-architecture aside", "20/12/2026")
      assert has_element?(view, "#delivery-architecture aside", "Executivo, duas revisões")
      assert has_element?(view, "#status-architecture", "Em desenvolvimento")

      {:ok, reload, _} =
        live(conn, ~p"/projects/#{project}/design-costs?item=architecture&tab=before")

      assert has_element?(reload, "#before-architecture-scope[checked]")
      assert has_element?(reload, "input[name='agreement[responsible]'][value='Ana']")

      reload
      |> form("#agreement-form-architecture", agreement: %{contracted: "10,50"})
      |> render_submit()

      assert has_element?(reload, "#agreement-form-architecture", "use ponto para os centavos")
      assert has_element?(reload, "input[name='agreement[contracted]'][value='10,50']")
      assert has_element?(reload, "#design-contracted", "R$26,000.00")

      reload
      |> form("#before-form-architecture")
      |> render_change(%{"review" => %{"unknown" => "true"}})

      assert has_element?(reload, "#flash-error", "Não foi possível salvar")
    end

    test "marcações antigas permanecem visíveis sem aprovar novas entregas", %{
      conn: conn,
      user: user
    } do
      project = legacy_design_project_fixture(user)
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/design-costs")
      assert has_element?(view, "#legacy-checklist", "Projeto arquitetônico executivo detalhado")
      assert has_element?(view, "#design-progress", "0/6")
      refute has_element?(view, "#delivery-form-architecture input[checked]")
    end
  end

  describe "Acesso protegido" do
    test "visitante entra e outra conta não encontra o projeto", %{conn: conn} do
      user = CasaEmDia.AccountsFixtures.user_fixture()
      project = project_fixture(user)

      assert {:error, {:redirect, %{to: "/users/log_in"}}} =
               live(conn, ~p"/projects/#{project}/design-costs")

      other_conn = log_in_user(conn, CasaEmDia.AccountsFixtures.user_fixture())

      assert_raise Ecto.NoResultsError, fn ->
        live(other_conn, ~p"/projects/#{project}/design-costs")
      end

      assert_raise Ecto.NoResultsError, fn ->
        live(other_conn, ~p"/planning-preview?#{%{project_id: project.id}}")
      end
    end
  end

  defp open_tab(view, key, tab) do
    unless has_element?(view, "#panel-#{key}") do
      view |> element("#toggle-#{key}", "Abrir") |> render_click()
      assert URI.decode_query(URI.parse(assert_patch(view)).query)["item"] == key
    end

    unless has_element?(view, "#tab-#{key}-#{tab}[aria-current='page']") do
      view |> element("#tab-#{key}-#{tab}") |> render_click()
      assert URI.decode_query(URI.parse(assert_patch(view)).query)["tab"] == tab
    end

    view
  end

  defp payment_form(view, "#payment-form-" <> key = selector, attrs) do
    open_tab(view, key, "payments")
    form(view, selector, attrs)
  end
end
