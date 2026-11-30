defmodule CasaEmDiaWeb.ProjectLive.ShowTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures

  test "shows both financing states and each intended standard", %{conn: conn} do
    user = user_fixture()
    conn = log_in_user(conn, user)

    for {standard, label, approved} <- [
          {:low, "Baixo", true},
          {:normal, "Normal", false},
          {:high, "Alto", true}
        ] do
      project =
        project_fixture(user, %{construction_standard: standard, financing_approved: approved})

      {:ok, view, html} = live(conn, ~p"/projects/#{project}")
      assert html =~ label
      assert html =~ if(approved, do: "Sim", else: "Não")
      assert html =~ "Nova Odessa"
      assert html =~ "São Paulo"
      assert has_element?(view, "#project-title", project.name)
      assert has_element?(view, "#edit-project[href='/projects/#{project.id}/edit']")
    end
  end

  test "foreign and nonexistent projects are not exposed", %{conn: conn} do
    project = project_fixture(user_fixture())
    conn = log_in_user(conn, user_fixture())

    for id <- [project.id, Ecto.UUID.generate(), "invalid"] do
      assert_raise Ecto.NoResultsError, fn -> live(conn, ~p"/projects/#{id}") end
      assert_raise Ecto.NoResultsError, fn -> live(conn, ~p"/projects/#{id}/edit") end
    end
  end
end
