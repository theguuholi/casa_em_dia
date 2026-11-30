defmodule CasaEmDiaWeb.ProjectLive.ShowTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures

  describe "handle_params/3 - project details" do
    test "given project details, when opening the page, then financing and standards are displayed",
         %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)

      for {standard, label, approved} <- [
            {:low, "Baixo", true},
            {:normal, "Normal", false},
            {:high, "Alto", true}
          ] do
        project =
          project_fixture(user, %{construction_standard: standard, financing_approved: approved})

        {:ok, view, _html} = live(conn, ~p"/projects/#{project}")
        assert has_element?(view, "section[aria-labelledby='project-title'] dl", label)

        assert has_element?(
                 view,
                 "section[aria-labelledby='project-title'] dl",
                 if(approved, do: "Sim", else: "Não")
               )

        assert has_element?(view, "section[aria-labelledby='project-title'] dl", "Nova Odessa")
        assert has_element?(view, "section[aria-labelledby='project-title'] dl", "São Paulo")
        assert has_element?(view, "#project-title", project.name)
        assert has_element?(view, "#edit-project[href='/projects/#{project.id}/edit']")
      end
    end
  end

  describe "handle_params/3 - authorization" do
    test "given foreign or missing projects, when opening details, then access is rejected", %{
      conn: conn
    } do
      project = project_fixture(user_fixture())
      conn = log_in_user(conn, user_fixture())

      for id <- [project.id, Ecto.UUID.generate(), "invalid"] do
        assert_raise Ecto.NoResultsError, fn -> live(conn, ~p"/projects/#{id}") end
      end
    end
  end
end
