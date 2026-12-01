defmodule CasaEmDiaWeb.ProjectLandLive.ReviewTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  describe "Review component — handle_event/3 interactions" do
    setup :register_and_log_in_user
    setup %{user: user}, do: %{project: project_fixture(user)}

    test "given complete answers, when finishing all steps, then the saved dashboard confirms its status",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")
      checks = Map.new(0..5, &{to_string(&1), %{answer: "yes"}})

      view
      |> form("#land-form", land: land_attributes(%{checks: checks}))
      |> put_submitter("#navigate-revisao")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{ctx.project}/land/new?etapa=revisao")
      assert has_element?(view, "#land-status", "Terreno seguro")
      assert has_element?(view, "#diagnosis-mode", "Em edição")
      result = view |> form("#land-form") |> render_submit()
      {:ok, show, _html} = follow_redirect(result, ctx.conn)
      assert has_element?(show, "#land-status", "Terreno seguro")
      assert has_element?(show, "#diagnosis-mode", "Diagnóstico salvo")
      assert has_element?(show, "#flash-info", "Terreno e diagnóstico salvos.")
      assert has_element?(show, "#saved-land-information > summary", "Consultar informações")
    end
  end
end
