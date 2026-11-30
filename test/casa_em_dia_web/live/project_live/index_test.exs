defmodule CasaEmDiaWeb.ProjectLive.IndexTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures

  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Projects

  test "anonymous users cannot enter any project page", %{conn: conn} do
    for path <- [
          ~p"/projects",
          ~p"/projects/new",
          ~p"/projects/#{Ecto.UUID.generate()}",
          ~p"/projects/#{Ecto.UUID.generate()}/edit"
        ] do
      assert {:error, {:redirect, %{to: "/users/log_in"}}} = live(conn, path)
    end
  end

  test "lists only owned projects and links to new, details and editing", %{conn: conn} do
    user = user_fixture()
    own = project_fixture(user)
    other = project_fixture(user_fixture(), %{name: "Private project"})
    {:ok, view, _} = conn |> log_in_user(user) |> live(~p"/projects")
    assert has_element?(view, "#projects-#{own.id}", own.name)
    refute has_element?(view, "#projects-#{other.id}")
    assert has_element?(view, "#new-project[href='/projects/new']")
    assert has_element?(view, "#projects-#{own.id} a[href='/projects/#{own.id}']")
    assert has_element?(view, "#projects-#{own.id} a[href='/projects/#{own.id}/edit']")
    refute has_element?(view, "#projects-empty")
  end

  test "deletion removes a project and the last deletion shows the empty state", %{conn: conn} do
    user = user_fixture()
    first = project_fixture(user)
    second = project_fixture(user, %{name: "Second"})
    {:ok, view, _} = conn |> log_in_user(user) |> live(~p"/projects")
    view |> element("#projects-#{first.id} button", "Excluir") |> render_click()
    refute has_element?(view, "#projects-#{first.id}")
    refute has_element?(view, "#projects-empty")
    view |> element("#projects-#{second.id} button", "Excluir") |> render_click()
    assert has_element?(view, "#projects-empty")
    assert Projects.list_projects(Scope.for_user(user)) == []
  end

  test "new accounts see a useful empty state", %{conn: conn} do
    {:ok, view, _} = conn |> log_in_user(user_fixture()) |> live(~p"/projects")
    assert has_element?(view, "#projects-empty", "Cadastre o endereço")
  end
end
