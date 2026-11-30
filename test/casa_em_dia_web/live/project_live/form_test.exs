defmodule CasaEmDiaWeb.ProjectLive.FormTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.GeographyFixtures
  import CasaEmDia.ProjectsFixtures

  setup :register_and_log_in_user

  setup do
    geography_fixture()
  end

  describe "mount/3 - initial state" do
    test "given an authenticated user, when opening the form, then states are available", %{
      conn: conn
    } do
      {:ok, view, _html} = live(conn, ~p"/projects/new")
      assert has_element?(view, "#project_state_id option[value='35']", "São Paulo")
      assert has_element?(view, "#project_city_ibge_code[disabled]")
      refute has_element?(view, "#city-search")
    end
  end

  describe "handle_params/3 - new and edit" do
    test "given an open form, when returning to projects, then the list is displayed", %{
      conn: conn
    } do
      {:ok, view, _html} = live(conn, ~p"/projects/new")

      result =
        view
        |> element(
          "section[aria-labelledby='project-form-title'] a[href='/projects']",
          "Voltar aos projetos"
        )
        |> render_click()

      {:ok, index, _html} = follow_redirect(result, conn, ~p"/projects")
      assert has_element?(index, "#projects-title", "Meus projetos")
      assert has_element?(index, "#projects-empty")
    end

    test "given a new project route, when opened, then the form is empty", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/projects/new")
      assert has_element?(view, "header h1#project-form-title", "Novo projeto")
      assert has_element?(view, "#project_name:not([value])")
    end

    test "given an owned project, when editing, then its location is selected", %{
      conn: conn,
      user: user
    } do
      project = project_fixture(user)
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/edit")
      assert has_element?(view, "header h1#project-form-title", "Editar projeto")
      assert has_element?(view, "#project_name[value='#{project.name}']")
      assert has_element?(view, "#project_state_id option[value='35'][selected]")
      assert has_element?(view, "#project_city_ibge_code option[value='3533403'][selected]")
    end

    test "given a foreign or missing project, when editing, then access is rejected", %{
      conn: conn
    } do
      project = project_fixture(user_fixture())

      for id <- [project.id, Ecto.UUID.generate(), "invalid"] do
        assert_raise Ecto.NoResultsError, fn -> live(conn, ~p"/projects/#{id}/edit") end
      end
    end
  end

  describe "handle_event/3 - validate" do
    test "given a selected city, when changing state, then city options and selection reset", %{
      conn: conn,
      user: user
    } do
      project = project_fixture(user)
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/edit")

      view
      |> form("#project-form", project: %{state_id: "31"})
      |> render_change(%{"_target" => ["project", "state_id"]})

      assert has_element?(view, "#project_city_ibge_code option[value='3106200']")
      refute has_element?(view, "#project_city_ibge_code option[value='3533403']")
      refute has_element?(view, "#project_city_ibge_code option[selected][value='3106200']")
    end

    test "given a short name, when validating, then its field shows the error", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/projects/new")
      view |> form("#project-form", project: %{name: "x"}) |> render_change()

      assert has_element?(
               view,
               "#project-form div:has(> input#project_name) p",
               "should be at least"
             )
    end

    test "given matching addresses, when validating, then only owned duplicates appear", %{
      conn: conn,
      user: user
    } do
      own = project_fixture(user)
      other = project_fixture(user_fixture(), %{name: "Hidden duplicate"})
      {:ok, view, _html} = live(conn, ~p"/projects/#{own}/edit")
      refute has_element?(view, "#duplicate-warning")
      {:ok, view, _html} = live(conn, ~p"/projects/new")

      view
      |> form("#project-form", project: %{state_id: "35"})
      |> render_change(%{"_target" => ["project", "state_id"]})

      view |> form("#project-form", project: project_attributes()) |> render_change()
      assert has_element?(view, "#duplicate-warning a[href='/projects/#{own.id}']")
      refute has_element?(view, "#duplicate-warning a[href='/projects/#{other.id}']")
    end
  end

  describe "handle_event/3 - save new" do
    test "given valid data and a duplicate, when saving, then navigation reaches the new project",
         %{conn: conn, user: user} do
      project_fixture(user)
      {:ok, view, _html} = live(conn, ~p"/projects/new")

      view
      |> form("#project-form", project: %{state_id: "35"})
      |> render_change(%{"_target" => ["project", "state_id"]})

      result =
        view
        |> form("#project-form", project: project_attributes(%{name: "Another project"}))
        |> render_submit()

      {:ok, show, _html} = follow_redirect(result, conn)
      assert has_element?(show, "#project-title", "Another project")
      assert has_element?(show, "#flash-info", "Projeto salvo.")
    end

    test "given a missing name, when saving, then the form shows the required error", %{
      conn: conn
    } do
      {:ok, view, _html} = live(conn, ~p"/projects/new")
      view |> form("#project-form", project: %{name: ""}) |> render_submit()
      assert has_element?(view, "#project-form div:has(> input#project_name) p", "can't be blank")
    end

    test "given a forged city from another state, when saving, then the city field shows rejection",
         %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/projects/new")
      render_submit(view, "save", %{"project" => project_attributes(%{state_id: 31})})

      assert has_element?(
               view,
               "#project-form div:has(> select#project_city_ibge_code) p",
               "selecione uma cidade"
             )
    end
  end

  describe "handle_event/3 - save edit" do
    setup %{user: user} do
      %{project: project_fixture(user)}
    end

    test "given an invalid deadline, when saving, then the form preserves input and shows the error",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/edit")
      view |> form("#project-form", project: %{target_months: 0}) |> render_submit()
      assert has_element?(view, "#project_target_months[value='0']")

      assert has_element?(
               view,
               "#project-form div:has(> input#project_target_months) p",
               "must be greater than"
             )
    end

    test "given valid edits, when saving, then the detail page reflects them", %{
      conn: conn,
      project: project
    } do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/edit")

      result =
        view
        |> form("#project-form", project: %{name: "Updated project", target_months: 18})
        |> render_submit()

      {:ok, show, _html} = follow_redirect(result, conn, ~p"/projects/#{project}")
      assert has_element?(show, "#project-title", "Updated project")
      assert has_element?(show, "#flash-info", "Projeto salvo.")
    end
  end
end
