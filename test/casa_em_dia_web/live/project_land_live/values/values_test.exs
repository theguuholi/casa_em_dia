defmodule CasaEmDiaWeb.ProjectLandLive.ValuesTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  describe "Values component — handle_event/3 interactions" do
    setup :register_and_log_in_user
    setup %{user: user}, do: %{project: project_fixture(user)}

    test "given standard money inputs, when validating and saving, then saving and editing preserve cents",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")

      for field <-
            ~w(asking_price market_reference_price infrastructure_estimate) do
        assert has_element?(
                 view,
                 "#land_#{field}[type='text'][inputmode='decimal']"
               )
      end

      view |> form("#land-form", land: %{asking_price: "abc"}) |> render_change()
      assert has_element?(view, "#land_asking_price[value='abc']")

      assert has_element?(
               view,
               "#land-form div:has(> input#land_asking_price) p",
               "is invalid"
             )

      result =
        view
        |> form("#land-form",
          land: land_attributes(%{asking_price: "320000.12", market_reference_price: "350000.00"})
        )
        |> render_submit()

      {:ok, show, _html} = follow_redirect(result, ctx.conn)
      assert has_element?(show, "#land-details dd", "R$320,000.12")
      assert has_element?(show, "#land-analysis dd", "R$29,999.88")
      result = show |> element("#edit-land", "Editar terreno") |> render_click()
      {:ok, edit, _html} = follow_redirect(result, ctx.conn)
      assert has_element?(edit, "#land_asking_price[value='R$320,000.12']")
      edit |> form("#land-form", land: %{asking_price: ""}) |> render_change()
      assert has_element?(edit, "#land_asking_price:not([value])")
    end
  end
end
