defmodule CasaEmDiaWeb.ProjectLandLive.ShowTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  setup :register_and_log_in_user
  setup %{user: user}, do: %{project: project_fixture(user)}

  describe "Acesso à consulta do terreno" do
    test "preciso entrar na conta para consultar o terreno", %{project: project} do
      assert {:error, {:redirect, %{to: "/users/log_in"}}} =
               live(build_conn(), ~p"/projects/#{project}/land")
    end
  end

  describe "Consultar e editar o terreno" do
    test "ao clicar em Terreno e Cadastrar terreno, abro o formulário",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}")
      result = view |> element("#project-land", "Terreno") |> render_click()
      {:ok, show, _html} = follow_redirect(result, conn)
      assert has_element?(show, "#land-empty")
      result = show |> element("#new-land", "Cadastrar terreno") |> render_click()
      {:ok, form_view, _html} = follow_redirect(result, conn)
      assert has_element?(form_view, "#land-form")
    end

    test "ao clicar em Editar terreno, encontro os dados salvos", %{
      conn: conn,
      project: project,
      user: user
    } do
      land_fixture(user, project, %{property_type: :subdivision})
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land")
      assert has_element?(view, "#land-details dd", "Loteamento")

      assert has_element?(
               view,
               "#check-closing_costs",
               "Custo de fechamento (ITBI, escritura, registro) já conferido?"
             )

      result = view |> element("#edit-land", "Editar terreno") |> render_click()
      {:ok, form_view, _html} = follow_redirect(result, conn)
      assert has_element?(form_view, "#land_property_type option[value=subdivision][selected]")
      refute has_element?(form_view, "#land_market_reference_source")
    end

    test "não consigo consultar o terreno de outro usuário ou projeto inexistente", %{conn: conn} do
      other = project_fixture(user_fixture())

      for id <- [other.id, Ecto.UUID.generate(), "invalid"] do
        assert_raise Ecto.NoResultsError, fn -> live(conn, ~p"/projects/#{id}/land") end
      end
    end
  end
end
