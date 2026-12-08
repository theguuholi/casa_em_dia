defmodule CasaEmDiaWeb.ProjectDesignLive.IndexTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures

  describe "handle_params/3 - navegação entre projeto e cronograma" do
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
  end

  describe "handle_params/3 - abas, expansão e conferências anteriores" do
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

  describe "handle_params/3 - acesso protegido" do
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
end
