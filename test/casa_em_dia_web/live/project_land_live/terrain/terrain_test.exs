defmodule CasaEmDiaWeb.ProjectLandLive.TerrainTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures

  describe "render/1 — terrain fields and validation" do
    setup :register_and_log_in_user

    setup %{user: user} do
      %{project: project_fixture(user)}
    end

    test "given the terrain step, when changing the slope, then the field and diagnosis update",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new?etapa=terreno")

      view |> form("#land-form", land: %{area_m2: "300", slope_percent: "30"}) |> render_change()

      assert has_element?(view, "#step-terreno:not([hidden]) #land_slope_percent[value='30']")
      assert has_element?(view, "#land-slope", "ILEGAL — acima do limite legal (30%)")
      assert has_element?(view, "#land-status", "Terreno inviável — declividade ilegal")
    end

    test "given the terrain step, when the area is invalid, then its field shows the error",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new?etapa=terreno")

      view |> form("#land-form", land: %{area_m2: "0"}) |> render_change()

      assert has_element?(
               view,
               "#step-terreno div:has(> input#land_area_m2) p",
               "must be greater than"
             )

      assert has_element?(view, "#analysis-pending")
    end

    test "given selected terrain options, when changing steps and returning, then the selections remain",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new?etapa=terreno")

      view
      |> form("#land-form",
        land: %{
          area_m2: "300",
          property_type: "subdivision",
          solar_orientation: "west",
          network_available: "no",
          individual_registration: "no"
        }
      )
      |> put_submitter("#next-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{ctx.project}/land/new?etapa=valores")
      view |> form("#land-form") |> put_submitter("#previous-step") |> render_submit()
      assert_patch(view, ~p"/projects/#{ctx.project}/land/new?etapa=terreno")

      assert has_element?(
               view,
               "#step-terreno:not([hidden]) #land_property_type option[value=subdivision][selected]"
             )

      assert has_element?(
               view,
               "#step-terreno #land_solar_orientation option[value=west][selected]"
             )

      assert has_element?(
               view,
               "#step-terreno #land_network_available option[value=no][selected]"
             )

      assert has_element?(
               view,
               "#step-terreno #land_individual_registration option[value=no][selected]"
             )
    end
  end
end
