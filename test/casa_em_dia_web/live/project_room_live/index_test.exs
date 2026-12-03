defmodule CasaEmDiaWeb.ProjectRoomLive.IndexTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.ProgramsFixtures

  describe "planning the rooms of an owned project" do
    setup %{conn: conn} do
      user = user_fixture()
      project = project_fixture(user)
      empty_program_fixture(user, project)
      %{conn: log_in_user(conn, user), project: project}
    end

    test "opens Ambientes after Terreno from the project and returns through its link", %{
      conn: conn,
      project: project
    } do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}")

      assert has_element?(
               view,
               "nav[aria-label='Páginas do projeto'] li:has(> #project-land) + li > #project-rooms",
               "Ambientes"
             )

      {:ok, rooms, _html} =
        view
        |> element("#project-rooms", "Ambientes")
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}/rooms")

      assert has_element?(rooms, "#rooms-title", "Ambientes")
      assert has_element?(rooms, "#rooms-empty", "Adicione")

      {:ok, details, _html} =
        rooms
        |> element("#back-project", project.name)
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}")

      assert has_element?(details, "#project-title", project.name)
    end

    test "adds a custom room and automatically saves area and weekly use", %{
      conn: conn,
      project: project
    } do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/rooms")
      view |> form("#add-room-form", new_room: %{name: "Ateliê"}) |> render_change()
      view |> form("#add-room-form", new_room: %{name: "Ateliê"}) |> render_submit()
      assert has_element?(view, "#new-room-name[value='']")
      assert has_element?(view, "#rooms-list > fieldset input[value='Ateliê']")

      view
      |> form("#program-form",
        program: %{
          rooms: %{"0" => %{name: "Ateliê", area: "12,5", frequency: "7", priority: "need"}}
        }
      )
      |> render_change()

      assert has_element?(view, "#useful-area", "12,5")
      assert has_element?(view, "#built-area", "14,4")
      assert has_element?(view, "#save-status", "Salvo")

      {:ok, details, _html} =
        view
        |> element("#back-project", project.name)
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}")

      {:ok, reopened, _html} =
        details
        |> element("#project-rooms", "Ambientes")
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}/rooms")

      assert has_element?(reopened, "#useful-area", "12,5")
      assert has_element?(reopened, "#rooms-list input[value='Ateliê']")
    end

    test "keeps invalid input visible without saving and accepts correcting it", %{
      conn: conn,
      project: project
    } do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/rooms")
      view |> form("#add-room-form", new_room: %{name: "Quarto"}) |> render_submit()

      view
      |> form("#program-form", program: %{rooms: %{"0" => %{frequency: "8", area: "-1"}}})
      |> render_change()

      assert has_element?(view, "#save-status", "não salvas")
      assert has_element?(view, "#rooms-list p", "informe de 0 a 7 dias")
      assert has_element?(view, "#rooms-list input[value='-1']")

      view
      |> form("#program-form",
        program: %{rooms: %{"0" => %{frequency: "0", area: "0", priority: "wish"}}}
      )
      |> render_change()

      assert has_element?(view, "#save-status", "Salvo")
      assert has_element?(view, "#useful-area", "0,0")
      assert has_element?(view, "#rooms-list [role='note']", "Pouco uso")
    end
  end

  describe "revising a room program" do
    setup %{conn: conn} do
      user = user_fixture()
      project = project_fixture(user)
      empty_program_fixture(user, project)
      %{conn: log_in_user(conn, user), project: project}
    end

    test "removes a room, updates the total and restores it with undo", %{
      conn: conn,
      project: project
    } do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/rooms")
      view |> form("#add-room-form", new_room: %{name: "Cozinha"}) |> render_submit()
      view |> form("#program-form", program: %{rooms: %{"0" => %{area: "12"}}}) |> render_change()
      view |> element("#rooms-list button", "Excluir") |> render_click()
      assert has_element?(view, "#rooms-empty")
      assert has_element?(view, "#built-area", "0,0")
      view |> element("#undo-remove", "Desfazer") |> render_click()
      assert has_element?(view, "#rooms-list input[value='Cozinha']")
      assert has_element?(view, "#built-area", "13,8")
      refute has_element?(view, "#undo-remove")
    end

    test "changes construction type and calculates the area without costs", %{
      conn: conn,
      project: project
    } do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/rooms")
      view |> form("#add-room-form", new_room: %{name: "Sala"}) |> render_submit()

      view
      |> form("#program-form", program: %{rooms: %{"0" => %{area: "100"}}})
      |> render_change()

      for {type, total} <- [
            {"traditional", "130,0"},
            {"two_storey", "145,0"},
            {"integrated", "115,0"}
          ] do
        view |> form("#program-form", program: %{typology: type}) |> render_change()
        assert has_element?(view, "#built-area", total)
      end

      assert has_element?(view, "#room-suggestions option[value='Closet']")
      assert has_element?(view, "#room-suggestions option[value='Banheiro da suíte']")
      refute has_element?(view, "input[name*='cost']")
    end

    test "adding and removing other rooms preserves invalid text until corrected", %{
      conn: conn,
      project: project
    } do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/rooms")
      view |> form("#add-room-form", new_room: %{name: "Quarto"}) |> render_submit()

      view
      |> form("#program-form", program: %{rooms: %{"0" => %{area: "abc"}}})
      |> render_change()

      view |> form("#add-room-form", new_room: %{name: "Banheiro"}) |> render_submit()
      assert has_element?(view, "#rooms-list input[value='abc']")
      assert has_element?(view, "#rooms-list input[value='Banheiro']")
      view |> element("#rooms-list fieldset:nth-of-type(2) button", "Excluir") |> render_click()
      assert has_element?(view, "#rooms-list input[value='abc']")
      assert has_element?(view, "#save-status", "não salvas")
      view |> form("#program-form", program: %{rooms: %{"0" => %{area: "10"}}}) |> render_submit()
      assert has_element?(view, "#save-status", "Salvo")
      assert has_element?(view, "#built-area", "11,5")
    end

    test "concurrent tabs display a conflict instead of overwriting another save", %{
      conn: conn,
      project: project
    } do
      {:ok, first, _html} = live(conn, ~p"/projects/#{project}/rooms")
      first |> form("#add-room-form", new_room: %{name: "Quarto"}) |> render_submit()
      {:ok, second, _html} = live(conn, ~p"/projects/#{project}/rooms")

      first
      |> form("#program-form", program: %{rooms: %{"0" => %{area: "20"}}})
      |> render_change()

      second
      |> form("#program-form", program: %{rooms: %{"0" => %{area: "30"}}})
      |> render_change()

      assert has_element?(second, "#save-status", "não salvas")
      assert has_element?(second, "#program-form [role='alert']", "outra aba")
      assert has_element?(first, "#useful-area", "20,0")
    end
  end

  describe "starting from the worksheet" do
    test "shows initial areas and keeps the owner's edits and removals after navigating back", %{
      conn: conn
    } do
      user = user_fixture()
      project = project_fixture(user)
      conn = log_in_user(conn, user)
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/rooms")
      assert has_element?(view, "#useful-area", "140,0")
      assert has_element?(view, "#built-area", "161,0")
      assert has_element?(view, "#rooms-list fieldset:nth-of-type(15)")
      refute has_element?(view, "#rooms-list fieldset:nth-of-type(16)")

      assert has_element?(
               view,
               "#rooms-list fieldset:nth-of-type(1) input[value='Sala de estar']"
             )

      assert has_element?(view, "#rooms-list fieldset:nth-of-type(1) input[value='30']")

      assert has_element?(
               view,
               "#rooms-list fieldset:nth-of-type(4) input[value='Suíte principal']"
             )

      assert has_element?(
               view,
               "#rooms-list fieldset:nth-of-type(10) input[name$='[area]']:not([value])"
             )

      view |> form("#program-form", program: %{rooms: %{"0" => %{area: "35"}}}) |> render_change()
      assert has_element?(view, "#useful-area", "145,0")
      view |> element("#rooms-list fieldset:nth-of-type(2) button", "Excluir") |> render_click()
      assert has_element?(view, "#useful-area", "133,0")

      {:ok, details, _html} =
        view
        |> element("#back-project", project.name)
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}")

      {:ok, reopened, _html} =
        details
        |> element("#project-rooms", "Ambientes")
        |> render_click()
        |> follow_redirect(conn, ~p"/projects/#{project}/rooms")

      assert has_element?(reopened, "#useful-area", "133,0")
      assert has_element?(reopened, "#rooms-list fieldset:nth-of-type(1) input[value='35']")
      refute has_element?(reopened, "#rooms-list input[value='Cozinha']")
    end
  end

  describe "access to the project" do
    test "requires login and rejects foreign, missing and malformed projects", %{conn: conn} do
      project = project_fixture(user_fixture())

      assert {:error, {:redirect, %{to: "/users/log_in"}}} =
               live(conn, ~p"/projects/#{project}/rooms")

      conn = log_in_user(conn, user_fixture())

      for id <- [project.id, Ecto.UUID.generate(), "invalid"] do
        assert_raise Ecto.NoResultsError, fn -> live(conn, ~p"/projects/#{id}/rooms") end
      end
    end
  end
end
