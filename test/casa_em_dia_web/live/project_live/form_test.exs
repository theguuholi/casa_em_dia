defmodule CasaEmDiaWeb.ProjectLive.FormTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.GeographyFixtures
  import CasaEmDia.ProjectsFixtures

  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Projects

  setup %{conn: conn} do
    geography_fixture()
    user = user_fixture()
    %{conn: log_in_user(conn, user), user: user}
  end

  test "state selection resets city and name search filters local options", %{conn: conn} do
    {:ok, view, _} = live(conn, ~p"/projects/new")
    assert has_element?(view, "#project_city_ibge_code[disabled]")

    render_change(view, "validate", %{
      "project" => %{"state_id" => "35"},
      "_target" => ["project", "state_id"]
    })

    assert has_element?(view, "#project_city_ibge_code option[value='3533403']")
    refute has_element?(view, "#project_city_ibge_code option[value='3106200']")

    render_change(view, "validate", %{
      "project" => %{"state_id" => "35", "city_ibge_code" => "3533403"},
      "_target" => ["city_search"],
      "city_search" => "sao"
    })

    assert has_element?(view, "#project_city_ibge_code option[value='3550308']")
    refute has_element?(view, "#project_city_ibge_code option[value='3533403']")
    refute has_element?(view, "#project_city_ibge_code option[selected][value='3533403']")

    render_change(view, "validate", %{
      "project" => %{"state_id" => "35"},
      "_target" => ["city_search"],
      "city_search" => "not a city"
    })

    assert has_element?(view, "#cities-empty")

    render_change(view, "validate", %{
      "project" => %{"state_id" => "31", "city_ibge_code" => "3533403"},
      "_target" => ["project", "state_id"]
    })

    assert has_element?(view, "#city-search[value='']")
    assert has_element?(view, "#project_city_ibge_code option[value='3106200']")
    refute has_element?(view, "#project_city_ibge_code option[value='3533403']")
  end

  test "creates with selected locality and ownership from session", %{conn: conn, user: user} do
    {:ok, view, _} = live(conn, ~p"/projects/new")

    render_change(view, "validate", %{
      "project" => %{"state_id" => "35"},
      "_target" => ["project", "state_id"]
    })

    view |> form("#project-form", project: project_attributes()) |> render_submit()
    [project] = Projects.list_projects(Scope.for_user(user))
    assert_redirect(view, ~p"/projects/#{project}")
    assert project.owner_id == user.id
    assert project.name == "Casa Peniel"
  end

  test "submit and validate show errors without persisting invalid data", %{
    conn: conn,
    user: user
  } do
    {:ok, view, _} = live(conn, ~p"/projects/new")

    assert render_change(view, "validate", %{"project" => %{"name" => "x"}}) =~
             "should be at least"

    assert render_submit(view, "save", %{"project" => %{"name" => ""}}) =~ "can&#39;t be blank"
    mismatch = project_attributes(%{state_id: 31})
    assert render_submit(view, "save", %{"project" => mismatch}) =~ "selecione uma cidade"
    assert Projects.list_projects(Scope.for_user(user)) == []
  end

  test "edits preload state/city and preserve original when submission fails", %{
    conn: conn,
    user: user
  } do
    project = project_fixture(user)
    {:ok, view, _} = live(conn, ~p"/projects/#{project}/edit")
    assert has_element?(view, "#project_state_id option[value='35'][selected]")
    assert has_element?(view, "#project_city_ibge_code option[value='3533403'][selected]")

    assert render_submit(view, "save", %{"project" => %{"target_months" => "0"}}) =~
             "must be greater than"

    assert Projects.get_project!(Scope.for_user(user), project.id).target_months ==
             12

    view
    |> form("#project-form", project: %{name: "Updated project", target_months: 18})
    |> render_submit()

    assert_redirect(view, ~p"/projects/#{project}")

    assert Projects.get_project!(Scope.for_user(user), project.id).name ==
             "Updated project"
  end

  test "duplicate warning is private and never prevents saving", %{conn: conn, user: user} do
    own = project_fixture(user)
    other = project_fixture(user_fixture(), %{name: "Hidden duplicate"})
    {:ok, view, _} = live(conn, ~p"/projects/new")
    render_change(view, "validate", %{"project" => project_attributes()})
    assert has_element?(view, "#duplicate-warning a[href='/projects/#{own.id}']")
    refute has_element?(view, "#duplicate-warning a[href='/projects/#{other.id}']")

    view
    |> form("#project-form", project: project_attributes(%{name: "Another project"}))
    |> render_submit()

    assert length(Projects.list_projects(Scope.for_user(user))) == 2
  end
end
