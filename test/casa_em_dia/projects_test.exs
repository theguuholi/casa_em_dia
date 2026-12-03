defmodule CasaEmDia.ProjectsTest do
  use CasaEmDia.DataCase, async: true

  import CasaEmDia.AccountsFixtures
  import CasaEmDia.GeographyFixtures
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures
  import CasaEmDia.ProgramsFixtures
  import CasaEmDia.DecisionsFixtures

  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Projects
  alias CasaEmDia.Projects.Project

  setup do
    geography_fixture()
    %{user: user_fixture(), other: user_fixture()}
  end

  test "create ignores owner injection and list/get preload only owned projects", %{
    user: user,
    other: other
  } do
    {:ok, project} =
      Projects.create_project(
        Scope.for_user(user),
        project_attributes(%{owner_id: other.id})
      )

    foreign = project_fixture(other)
    assert project.owner_id == user.id

    assert [%Project{id: id, city: %{state: %{abbreviation: "SP"}}}] =
             Projects.list_projects(Scope.for_user(user))

    assert id == project.id
    assert Projects.get_project!(Scope.for_user(user), id).state_id == 35

    assert_raise Ecto.NoResultsError, fn ->
      Projects.get_project!(Scope.for_user(user), foreign.id)
    end

    assert_raise Ecto.NoResultsError, fn ->
      Projects.get_project!(Scope.for_user(user), Ecto.UUID.generate())
    end

    assert_raise Ecto.NoResultsError, fn ->
      Projects.get_project!(Scope.for_user(user), "invalid")
    end
  end

  test "optional preloads load only requested associations and preserve missing records", %{
    user: user
  } do
    scope = Scope.for_user(user)
    project = project_fixture(user)
    basic = Projects.get_project!(scope, project.id, [])
    assert basic.city.state.abbreviation == "SP"
    assert basic.state_id == 35
    refute Ecto.assoc_loaded?(basic.program)
    refute Ecto.assoc_loaded?(basic.budget)
    refute Ecto.assoc_loaded?(basic.land)
    refute Ecto.assoc_loaded?(basic.decision)

    empty = Projects.get_project!(scope, project.id, [:program, :budget, :land, :decision])
    assert is_nil(empty.program)
    assert is_nil(empty.budget)
    assert is_nil(empty.land)
    assert is_nil(empty.decision)

    land = land_fixture(user, project)
    program = program_fixture(user, project, %{rooms: [%{name: "Sala", area: "40"}]})
    decision = decision_fixture(user, project, %{has_land: true})

    {:ok, budget} =
      CasaEmDia.Budgets.save_budget(scope, CasaEmDia.Budgets.get_budget(scope, project), %{
        fee_per_m2: "120"
      })

    loaded =
      Projects.get_project!(scope, project.id, [:program, :budget, :decision, land: :checks])

    assert loaded.program.id == program.id
    assert loaded.program.rooms |> hd() |> Map.fetch!(:name) == "Sala"
    assert loaded.budget.id == budget.id
    assert loaded.budget.fee_per_m2 == Money.new(12_000)
    assert loaded.decision.id == decision.id
    assert loaded.land.id == land.id
    assert Ecto.assoc_loaded?(loaded.land.checks)
    assert loaded.city.state.abbreviation == "SP"
  end

  test "custom preloads cannot bypass project ownership or invalid IDs", %{
    user: user,
    other: other
  } do
    project = project_fixture(other)
    land_fixture(other, project)

    for id <- [project.id, Ecto.UUID.generate(), "invalid"] do
      assert_raise Ecto.NoResultsError, fn ->
        Projects.get_project!(Scope.for_user(user), id, [:program, :budget, :land, :decision])
      end
    end
  end

  test "updates values, does not transfer ownership, and deletes within scope", %{
    user: user,
    other: other
  } do
    project = project_fixture(user)

    attrs = %{
      name: "Reforma",
      state_id: 31,
      city_ibge_code: 3_106_200,
      financing_approved: false,
      construction_standard: "high",
      owner_id: other.id
    }

    assert {:ok, updated} =
             Projects.update_project(Scope.for_user(user), project, attrs)

    assert updated.name == "Reforma"
    assert updated.owner_id == user.id
    assert updated.construction_standard == :high
    assert updated.financing_approved == false

    assert Projects.get_project!(Scope.for_user(user), project.id).city.state_id ==
             31

    assert {:ok, _} = Projects.delete_project(Scope.for_user(user), updated)
    assert [] = Projects.list_projects(Scope.for_user(user))
  end

  test "all persisted operations reject another account even with a forged struct", %{
    user: user,
    other: other
  } do
    project = project_fixture(other)
    forged = %{project | owner_id: user.id}

    assert_raise Ecto.NoResultsError, fn ->
      Projects.change_project(Scope.for_user(user), forged)
    end

    assert_raise Ecto.NoResultsError, fn ->
      Projects.update_project(Scope.for_user(user), forged, %{name: "stolen"})
    end

    assert_raise Ecto.NoResultsError, fn ->
      Projects.delete_project(Scope.for_user(user), forged)
    end

    assert Projects.get_project!(Scope.for_user(other), project.id).name ==
             project.name
  end

  test "invalid submissions leave stored data unchanged", %{user: user} do
    assert {:error, changeset} =
             Projects.create_project(Scope.for_user(user), %{})

    assert "can't be blank" in errors_on(changeset).name
    project = project_fixture(user)

    assert {:error, _} =
             Projects.update_project(Scope.for_user(user), project, %{
               target_months: 0
             })

    assert Projects.get_project!(Scope.for_user(user), project.id).target_months ==
             12

    assert Projects.change_project(Scope.for_user(user), project).valid?
  end

  test "duplicates are advisory, normalized, city-specific and private", %{
    user: user,
    other: other
  } do
    existing = project_fixture(user)
    project_fixture(other)
    attrs = project_attributes(%{address: "  RUA   DAS FLORES, 100, CASA 2  "})

    changeset =
      Projects.change_project(Scope.for_user(user), %Project{}, attrs)

    assert [%Project{id: id}] =
             Projects.similar_projects(Scope.for_user(user), changeset)

    assert id == existing.id
    assert {:ok, _} = Projects.create_project(Scope.for_user(user), attrs)

    assert [] =
             Projects.similar_projects(
               Scope.for_user(user),
               Projects.change_project(Scope.for_user(user), %Project{})
             )

    assert [] =
             Projects.similar_projects(
               Scope.for_user(user),
               Ecto.Changeset.change(%Project{city_ibge_code: 3_533_403, address_key: ""})
             )

    other_city =
      Projects.change_project(
        Scope.for_user(user),
        %Project{},
        Map.merge(attrs, %{state_id: 31, city_ibge_code: 3_106_200})
      )

    assert [] = Projects.similar_projects(Scope.for_user(user), other_city)

    foreign_only =
      Projects.change_project(
        Scope.for_user(other),
        %Project{},
        project_attributes(%{address: "Only mine"})
      )

    assert [] = Projects.similar_projects(Scope.for_user(other), foreign_only)
  end

  test "duplicate hints exclude the project being edited", %{user: user} do
    project = project_fixture(user)

    assert [] =
             Projects.similar_projects(
               Scope.for_user(user),
               Projects.change_project(Scope.for_user(user), project)
             )
  end
end
