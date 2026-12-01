defmodule CasaEmDiaWeb.ProjectLandLive.ReviewTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  describe "Revisão antes de salvar" do
    setup :register_and_log_in_user

    setup %{user: user} do
      project = project_fixture(user)
      land_fixture(user, project)
      %{project: project}
    end

    test "ao abrir a revisão, vejo um único veredito e o resumo do projeto",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/edit?step=4")

      assert has_element?(view, "#step-revisao h3", "Terreno seguro")
      refute has_element?(view, "#step-revisao > div > p", "Terreno seguro")
      assert has_element?(view, "#step-revisao dl dd", project.name)
      assert has_element?(view, "#step-revisao dl dd", project.address)
      assert has_element?(view, "#step-revisao dl dd", "R$300,000.00")
      assert has_element?(view, "#save-land", "Salvar terreno")
    end

    test "ao aumentar o preço e clicar em Revisão, vejo o risco e o custo atualizado",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/edit?step=2")

      view
      |> form("#land-form", land: %{asking_price: "330000"})
      |> put_submitter("#navigate-4")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/edit?step=4")
      assert has_element?(view, "#step-revisao h3", "Risco investigável")
      assert has_element?(view, "#step-revisao > div > p", "custo real supera o valor de mercado")
      assert has_element?(view, "#step-revisao dl dd", "R$330,000.00")
    end
  end
end
