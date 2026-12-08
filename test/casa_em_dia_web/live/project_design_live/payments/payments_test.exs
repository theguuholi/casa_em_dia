defmodule CasaEmDiaWeb.ProjectDesignLive.PaymentsTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures

  describe "handle_event/3 - registro e edição de pagamentos" do
    setup :register_and_log_in_user

    test "previsões iniciais permanecem separadas dos pagamentos", %{conn: conn, user: user} do
      project = project_fixture(user)
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/design-costs")

      open_tab(view, "architecture", "payments")
      assert has_element?(view, "#payments-architecture", "Nenhum pagamento neste item.")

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

      view
      |> form("#payment-form-structural",
        expense: %{amount: "50", paid_on: "2026-12-04", description: "Segunda parcela"}
      )
      |> render_submit()

      assert has_element?(view, "#design-actual", "R$150.00")
      assert has_element?(view, "#edit-expense-amount[value='10,50']")
      assert has_element?(view, "#edit-expense-form [role='alert']")
      view |> element("#cancel-edit-expense", "Cancelar") |> render_click()
      refute has_element?(view, "#edit-expense-form")
      assert has_element?(view, "#history-structural", "Entrada")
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
