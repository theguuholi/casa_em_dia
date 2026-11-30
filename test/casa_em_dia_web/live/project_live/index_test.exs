defmodule CasaEmDiaWeb.ProjectLive.IndexTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures

  describe "on_mount/4 - authorization" do
    test "given an anonymous visitor, when opening project pages, then login is required", %{
      conn: conn
    } do
      for path <- [
            ~p"/projects",
            ~p"/projects/new",
            ~p"/projects/#{Ecto.UUID.generate()}",
            ~p"/projects/#{Ecto.UUID.generate()}/edit"
          ] do
        assert {:error, {:redirect, %{to: "/users/log_in"}}} = live(conn, path)
      end
    end
  end

  describe "mount/3 - initial state" do
    test "given projects from two owners, when listing, then only owned projects and actions appear",
         %{conn: conn} do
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
  end

  describe "handle_event/3 - delete" do
    test "given two projects, when deleting both, then the stream shows the empty state", %{
      conn: conn
    } do
      user = user_fixture()
      first = project_fixture(user)
      second = project_fixture(user, %{name: "Second"})
      {:ok, view, _} = conn |> log_in_user(user) |> live(~p"/projects")

      view
      |> element("#projects > article#projects-#{first.id} > nav > button", "Excluir")
      |> render_click()

      refute has_element?(view, "#projects-#{first.id}")
      refute has_element?(view, "#projects-empty")

      view
      |> element("#projects > article#projects-#{second.id} > nav > button", "Excluir")
      |> render_click()

      assert has_element?(view, "#projects-empty")
      {:ok, reloaded, _html} = conn |> log_in_user(user) |> live(~p"/projects")
      assert has_element?(reloaded, "#projects-empty")
      refute has_element?(reloaded, "#projects > article")
    end
  end

  describe "mount/3 - empty state" do
    test "given a new account, when listing projects, then the next step is explained", %{
      conn: conn
    } do
      {:ok, view, _} = conn |> log_in_user(user_fixture()) |> live(~p"/projects")
      assert has_element?(view, "#projects-empty", "Cadastre o endereço")
    end
  end
end
