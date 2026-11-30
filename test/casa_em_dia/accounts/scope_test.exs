defmodule CasaEmDia.Accounts.ScopeTest do
  use CasaEmDia.DataCase, async: true

  import CasaEmDia.AccountsFixtures

  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Projects
  alias CasaEmDia.Projects.Project

  test "wraps the authenticated account and represents anonymous requests as nil" do
    user = user_fixture()
    assert %Scope{user: ^user} = Scope.for_user(user)
    assert Scope.for_user(nil) == nil
    assert %Scope{user: %{id: id}} = user_scope_fixture()
    assert id != user.id
  end

  test "owned project APIs reject users without a scope and anonymous scopes" do
    for invalid <- [nil, %Scope{}, user_fixture()] do
      assert_raise FunctionClauseError, fn -> Projects.list_projects(invalid) end

      assert_raise FunctionClauseError, fn ->
        Projects.get_project!(invalid, Ecto.UUID.generate())
      end

      assert_raise FunctionClauseError, fn -> Projects.create_project(invalid, %{}) end
      assert_raise FunctionClauseError, fn -> Projects.change_project(invalid, %Project{}) end

      assert_raise FunctionClauseError, fn ->
        Projects.update_project(invalid, %Project{}, %{})
      end

      assert_raise FunctionClauseError, fn -> Projects.delete_project(invalid, %Project{}) end

      assert_raise FunctionClauseError, fn ->
        Projects.similar_projects(invalid, Ecto.Changeset.change(%Project{}))
      end
    end
  end
end
