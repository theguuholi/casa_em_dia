defmodule CasaEmDiaWeb.ProjectLandLive.ReviewTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  describe "render/1 — review summary" do
    setup :register_and_log_in_user

    setup %{user: user} do
      project = project_fixture(user)
      land_fixture(user, project)
      %{project: project}
    end

    test "given saved inputs, when opening review, then the component shows one verdict and project details",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/edit?etapa=revisao")

      assert has_element?(view, "#step-revisao:not([hidden]) h3", "Terreno seguro")
      refute has_element?(view, "#step-revisao > div > p", "Terreno seguro")
      assert has_element?(view, "#step-revisao dl dd", ctx.project.name)
      assert has_element?(view, "#step-revisao dl dd", ctx.project.address)
      assert has_element?(view, "#step-revisao dl dd", "R$300,000.00")
      assert has_element?(view, "#save-land", "Salvar terreno")
    end

    test "given a changed market risk, when continuing to review, then it displays the reason and current cost",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/edit?etapa=valores")

      view
      |> form("#land-form", land: %{asking_price: "330000"})
      |> put_submitter("#navigate-revisao")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{ctx.project}/land/edit?etapa=revisao")
      assert has_element?(view, "#step-revisao:not([hidden]) h3", "Risco investigável")
      assert has_element?(view, "#step-revisao > div > p", "custo real supera o valor de mercado")
      assert has_element?(view, "#step-revisao dl dd", "R$330,000.00")
    end
  end
end
