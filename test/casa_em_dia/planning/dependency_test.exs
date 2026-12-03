defmodule CasaEmDia.Planning.DependencyTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Planning
  alias CasaEmDia.Planning.Dependency

  test "validates relation type and protects endpoints from parameters" do
    dependency = %Dependency{
      project_id: Ecto.UUID.generate(),
      predecessor_id: Ecto.UUID.generate(),
      successor_id: Ecto.UUID.generate()
    }

    for kind <- [:start_to_start, :finish_to_start],
        do: assert(Dependency.changeset(dependency, %{kind: kind}).valid?)

    refute Dependency.changeset(dependency, %{kind: "invalid"}).valid?
    refute Dependency.changeset(%Dependency{}, %{}).valid?

    assert Dependency.changeset(dependency, %{
             project_id: "bad",
             predecessor_id: "bad",
             successor_id: "bad"
           }).changes == %{}
  end

  test "composite foreign keys reject cross-project dependencies and self references" do
    user = user_fixture()
    scope = Scope.for_user(user)
    project = project_fixture(user)
    other = project_fixture(user)
    {:ok, a} = Planning.create_stage(scope, project.id, %{name: "A"})
    {:ok, b} = Planning.create_stage(scope, other.id, %{name: "B"})

    for {from, to} <- [{a.id, b.id}, {b.id, a.id}] do
      assert {:error, _} =
               Repo.insert(
                 Dependency.changeset(
                   %Dependency{project_id: project.id, predecessor_id: from, successor_id: to},
                   %{}
                 ),
                 mode: :savepoint
               )
    end

    assert {:error, _} =
             Repo.insert(
               Dependency.changeset(
                 %Dependency{project_id: project.id, predecessor_id: a.id, successor_id: a.id},
                 %{}
               ),
               mode: :savepoint
             )

    {:ok, c} = Planning.create_stage(scope, project.id, %{name: "C"})
    {:ok, edge} = Planning.add_dependency(scope, project.id, a.id, c.id)

    assert_raise Postgrex.Error, fn ->
      Repo.query!(
        "UPDATE stage_dependencies SET kind = 'invalid' WHERE id = $1",
        [Ecto.UUID.dump!(edge.id)],
        mode: :savepoint
      )
    end
  end
end
