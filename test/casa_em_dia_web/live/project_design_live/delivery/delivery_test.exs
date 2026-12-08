defmodule CasaEmDiaWeb.ProjectDesignLive.DeliveryTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures

  describe "handle_event/3 - conclusão e reabertura de entregas" do
    setup :register_and_log_in_user

    test "conferência inválida exibe erro local e permite corrigir", %{conn: conn, user: user} do
      project = project_fixture(user)
      {:ok, view, _} = live(conn, ~p"/projects/#{project}/design-costs")
      assert has_element?(view, "#delivery-form-architecture[phx-target]")

      view
      |> form("#delivery-form-architecture")
      |> render_change(%{"review" => %{"unknown" => "true"}})

      assert has_element?(
               view,
               "#delivery-error-architecture[role='alert']",
               "Não foi possível salvar"
             )

      view |> form("#delivery-form-architecture", review: %{"1" => "true"}) |> render_change()
      refute has_element?(view, "#delivery-error-architecture")
      assert has_element?(view, "#delivery-architecture-1[checked]")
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
