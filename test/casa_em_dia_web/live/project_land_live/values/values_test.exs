defmodule CasaEmDiaWeb.ProjectLandLive.ValuesTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  describe "render/1 — money fields" do
    setup :register_and_log_in_user

    setup %{user: user} do
      project = project_fixture(user)
      land_fixture(user, project)
      %{project: project}
    end

    test "given the values step, when opening it, then standard inputs show stored amounts",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/edit?etapa=valores")

      assert has_element?(
               view,
               "#step-valores:not([hidden]) #land_asking_price[type=text][inputmode=decimal][value='R$300,000.00']"
             )

      assert has_element?(
               view,
               "#step-valores #land_market_reference_price[value='R$320,000.00']"
             )

      assert has_element?(view, "#step-valores #land_infrastructure_estimate[value='R$0.00']")
    end

    test "given invalid money, when validating, then the field keeps the text and displays its error",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/edit?etapa=valores")

      view |> form("#land-form", land: %{asking_price: "abc"}) |> render_change()

      assert has_element?(view, "#step-valores #land_asking_price[value=abc]")

      assert has_element?(
               view,
               "#step-valores div:has(> input#land_asking_price) p",
               "is invalid"
             )
    end

    test "given an optional amount, when clearing it, then the input becomes blank", ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/edit?etapa=valores")

      view |> form("#land-form", land: %{asking_price: ""}) |> render_change()

      assert has_element?(view, "#step-valores #land_asking_price:not([value])")
    end

    test "given an amount with cents, when saving and reopening, then the native input preserves them",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/edit?etapa=valores")

      result =
        view
        |> form("#land-form",
          land: %{asking_price: "320000.12", market_reference_price: "350000"}
        )
        |> render_submit()

      {:ok, show, _html} = follow_redirect(result, ctx.conn)
      assert has_element?(show, "#land-total", "R$320,000.12")
      assert has_element?(show, "#land-difference", "R$29,999.88")
      result = show |> element("#edit-land", "Editar terreno") |> render_click()
      {:ok, edit, _html} = follow_redirect(result, ctx.conn)
      edit |> form("#land-form") |> put_submitter("#navigate-valores") |> render_submit()

      assert_patch(edit, ~p"/projects/#{ctx.project}/land/edit?etapa=valores")

      assert has_element?(
               edit,
               "#step-valores:not([hidden]) #land_asking_price[value='R$320,000.12']"
             )
    end
  end
end
