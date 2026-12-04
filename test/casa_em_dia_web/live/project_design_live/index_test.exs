defmodule CasaEmDiaWeb.ProjectDesignLive.IndexTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures

  describe "Registro dos pagamentos de projetos e aprovações" do
    setup :register_and_log_in_user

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
      |> form("#payment-form-architecture",
        expense: %{amount: "2000.00", paid_on: "2026-12-04", description: "Entrada do executivo"}
      )
      |> render_submit()

      assert has_element?(view, "#item-architecture", "R$2,000.00")
      assert has_element?(view, "#history-architecture", "Entrada do executivo")
      refute has_element?(view, "#history-structural")
      {:ok, reloaded, _} = live(conn, ~p"/projects/#{project}/design-costs")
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
      |> form("#payment-form-architecture",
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
      assert has_element?(reloaded, "#design-actual", "R$15,000.00")
      refute has_element?(reloaded, "#excess-architecture")
      result = reloaded |> element("#design-back", project.name) |> render_click()
      assert_redirect(reloaded, ~p"/projects/#{project}")
      {:ok, dashboard, _} = follow_redirect(result, conn)
      assert has_element?(dashboard, "#project-title", project.name)
    end

    test "seis itens e outro projeto mantêm históricos independentes", %{conn: conn, user: user} do
      project = project_fixture(user)
      other = project_fixture(user, %{name: "Outra casa"})
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/design-costs")

      for item <- ~w(architecture structural electrical plumbing coordination approvals) do
        view
        |> form("#payment-form-#{item}",
          expense: %{amount: "10.01", paid_on: "2026-12-04", description: "Pagamento #{item}"}
        )
        |> render_submit()

        assert has_element?(view, "#history-#{item}", "Pagamento #{item}")
        assert has_element?(view, "#actual-#{item}", "R$10.01")
      end

      assert has_element?(view, "#design-actual", "R$60.06")
      assert has_element?(view, "#design-count", "6")
      {:ok, other_view, _} = live(conn, ~p"/projects/#{other}/design-costs")
      assert has_element?(other_view, "#design-count", "0")
      refute has_element?(other_view, "[id^='history-']")
    end

    test "dados inválidos não criam gasto e mantêm os campos para correção", %{
      conn: conn,
      user: user
    } do
      project = project_fixture(user)
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/design-costs")

      view
      |> form("#payment-form-structural", expense: %{amount: "0", paid_on: "", description: ""})
      |> render_submit()

      assert has_element?(view, "#payment-form-structural [role='alert']")
      refute has_element?(view, "#history-structural")
      assert has_element?(view, "#design-actual", "R$0.00")

      view
      |> form("#payment-form-structural",
        expense: %{amount: "10,50", paid_on: "2026-12-04", description: "Parcela"}
      )
      |> render_submit()

      assert has_element?(view, "#payment-form-structural", "use ponto para os centavos")
      assert has_element?(view, "#amount-structural[value='10,50']")
      refute has_element?(view, "#history-structural")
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
end
