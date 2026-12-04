defmodule CasaEmDiaWeb.ProjectDesignLive.ContractTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures

  describe "handle_event/3 - contratação e conferências" do
    setup :register_and_log_in_user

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

      assert has_element?(reload, "#contract-error-architecture", "Não foi possível salvar")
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
