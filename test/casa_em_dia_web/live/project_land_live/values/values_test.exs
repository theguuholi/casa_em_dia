defmodule CasaEmDiaWeb.ProjectLandLive.ValuesTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  describe "Valores do terreno" do
    setup :register_and_log_in_user

    setup %{user: user} do
      project = project_fixture(user)
      land_fixture(user, project)
      %{project: project}
    end

    test "ao abrir Valores, vejo os valores monetários salvos nos campos",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/edit?step=2")

      assert has_element?(
               view,
               "#step-valores #land_asking_price[type=text][inputmode=decimal][value='R$300,000.00']"
             )

      assert has_element?(
               view,
               "#step-valores #land_market_reference_price[value='R$320,000.00']"
             )

      assert has_element?(view, "#step-valores #land_infrastructure_estimate[value='R$0.00']")
    end

    test "ao digitar texto no preço, vejo o erro e mantenho o texto para corrigir",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/edit?step=2")

      view
      |> form("#land-form", land: %{asking_price: "abc"})
      |> render_change()

      assert has_element?(view, "#step-valores #land_asking_price[value=abc]")

      assert has_element?(
               view,
               "#step-valores div:has(> input#land_asking_price) p",
               "is invalid"
             )
    end

    test "ao apagar um valor opcional, o campo permanece vazio", %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/edit?step=2")

      view
      |> form("#land-form", land: %{asking_price: ""})
      |> render_change()

      assert has_element?(view, "#step-valores #land_asking_price:not([value])")
    end

    test "ao salvar e reabrir a edição, os centavos permanecem corretos",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/edit?step=2")

      result =
        view
        |> form("#land-form",
          land: %{asking_price: "320000.12", market_reference_price: "350000"}
        )
        |> render_submit()

      {:ok, show, _html} = follow_redirect(result, conn)
      assert has_element?(show, "#land-total", "R$320,000.12")
      assert has_element?(show, "#land-difference", "R$29,999.88")
      result = show |> element("#edit-land", "Editar terreno") |> render_click()
      {:ok, edit, _html} = follow_redirect(result, conn)

      edit
      |> form("#land-form")
      |> put_submitter("#navigate-2")
      |> render_submit()

      assert_patch(edit, ~p"/projects/#{project}/land/edit?step=2")

      assert has_element?(
               edit,
               "#step-valores #land_asking_price[value='R$320,000.12']"
             )
    end
  end
end
