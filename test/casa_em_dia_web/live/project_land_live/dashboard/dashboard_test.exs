defmodule CasaEmDiaWeb.ProjectLandLive.DashboardTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  describe "Dashboard component — handle_event/3 interactions" do
    setup :register_and_log_in_user
    setup %{user: user}, do: %{project: project_fixture(user)}

    test "given the spreadsheet example, when filling values, then estimates update without navigation",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")
      view |> form("#land-form", land: land_attributes()) |> render_change()
      refute has_element?(view, "#analysis-pending")
      assert has_element?(view, "#land-analysis dd", "6,3")
      assert has_element?(view, "#land-analysis dd", "R$300,000.00")
      assert has_element?(view, "#land-analysis dd", "R$20,000.00")
      view |> form("#land-form", land: %{area_m2: "0"}) |> render_change()
      assert has_element?(view, "#analysis-pending")

      assert has_element?(
               view,
               "#land-form div:has(> input#land_area_m2) p",
               "must be greater than"
             )
    end
  end
end
