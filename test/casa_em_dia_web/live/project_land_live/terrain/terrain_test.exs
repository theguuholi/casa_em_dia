defmodule CasaEmDiaWeb.ProjectLandLive.TerrainTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures

  describe "Dados do terreno" do
    setup :register_and_log_in_user

    setup %{user: user} do
      %{project: project_fixture(user)}
    end

    test "ao alterar a declividade, vejo o campo e o diagnóstico atualizados",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/new?step=1")

      view
      |> form("#land-form", land: %{area_m2: "300", slope_percent: "30"})
      |> render_change()

      assert has_element?(view, "#step-terreno #land_slope_percent[value='30']")
      assert has_element?(view, "#land-slope", "Muito alta — declividade de 30% ou mais")
      assert has_element?(view, "#land-status", "Terreno inviável — declividade elevada")
    end

    test "ao informar área zero, vejo o erro no campo",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/new?step=1")

      view
      |> form("#land-form", land: %{area_m2: "0"})
      |> render_change()

      assert has_element?(
               view,
               "#step-terreno div:has(> input#land_area_m2) p",
               "must be greater than"
             )

      assert has_element?(view, "#analysis-pending")
    end

    test "ao continuar e voltar, mantenho as opções do terreno selecionadas",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/new?step=1")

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

      assert_patch(view, ~p"/projects/#{project}/land/new?step=2")
      assert has_element?(view, "#step-valores")
      refute has_element?(view, "#step-terreno")

      view
      |> form("#land-form")
      |> put_submitter("#previous-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/new?step=1")

      assert has_element?(
               view,
               "#step-terreno #land_property_type option[value=subdivision][selected]"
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
