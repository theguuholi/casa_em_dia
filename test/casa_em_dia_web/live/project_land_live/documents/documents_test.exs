defmodule CasaEmDiaWeb.ProjectLandLive.DocumentsTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures

  describe "Documents component — handle_event/3 interactions" do
    setup :register_and_log_in_user
    setup %{user: user}, do: %{project: project_fixture(user)}

    test "given a documentary answer, when changing it, then the preview shows a negative check",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")

      view
      |> form("#land-form",
        land: %{area_m2: "300", checks: %{"0" => %{answer: "no"}}}
      )
      |> render_change()

      assert has_element?(view, "#land-documents", "1")
      assert has_element?(view, "#check-subdivision_approval option[value=no][selected]")
    end
  end
end
