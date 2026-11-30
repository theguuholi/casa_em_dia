defmodule CasaEmDiaWeb.ProjectLandLive.ShowTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  setup :register_and_log_in_user
  setup %{user: user}, do: %{project: project_fixture(user)}

  describe "mount/3 - authentication" do
    test "given no login, when opening a dossier, then login is required", ctx do
      assert {:error, {:redirect, %{to: "/users/log_in"}}} =
               live(build_conn(), ~p"/projects/#{ctx.project}/land")
    end
  end

  describe "handle_params/3 - dossier" do
    test "given no land, when navigating from the project, then the empty state links to creation",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}")
      result = view |> element("#project-land", "Terreno") |> render_click()
      {:ok, show, _html} = follow_redirect(result, ctx.conn)
      assert has_element?(show, "#land-empty")
      result = show |> element("#new-land", "Cadastrar terreno") |> render_click()
      {:ok, form_view, _html} = follow_redirect(result, ctx.conn)
      assert has_element?(form_view, "#land-form")
    end

    test "given saved values, when opening and editing, then the form retains them", ctx do
      land_fixture(ctx.user, ctx.project, %{
        market_reference_date: ~D[2026-11-01],
        market_reference_source: "Avaliação local",
        notes: "Lote 10"
      })

      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land")
      assert has_element?(view, "#land-details dd", "Avaliação local")
      assert has_element?(view, "#land-details dd", "2026-11-01")
      assert has_element?(view, "#land-details dd", "Lote 10")
      assert has_element?(view, "#land-checklist li#check-closing_costs", "Pendente")
      result = view |> element("#edit-land", "Editar terreno") |> render_click()
      {:ok, form_view, _html} = follow_redirect(result, ctx.conn)
      assert has_element?(form_view, "#land_market_reference_source[value='Avaliação local']")
    end

    test "given foreign or invalid IDs, when opening, then access is rejected", ctx do
      other = project_fixture(user_fixture())

      for id <- [other.id, Ecto.UUID.generate(), "invalid"] do
        assert_raise Ecto.NoResultsError, fn -> live(ctx.conn, ~p"/projects/#{id}/land") end
      end
    end
  end
end
