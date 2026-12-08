defmodule CasaEmDia.DecisionsTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Decisions
  alias CasaEmDia.Programs

  setup do
    user = user_fixture()
    %{user: user, scope: Scope.for_user(user), project: project_fixture(user)}
  end

  test "saves one comparison, preserves rejected values and detects stale revisions", %{
    scope: scope,
    project: project
  } do
    draft = Decisions.get_decision(scope, project)
    assert draft.ready_price == nil

    {:ok, first} =
      Decisions.save_decision(scope, draft, %{ready_price: "1800000", has_property: true})

    assert Decisions.get_decision(scope, project).id == first.id
    {:ok, next} = Decisions.save_decision(scope, first, %{monthly_rent: "4300"})
    assert {:error, cs} = Decisions.save_decision(scope, first, %{monthly_rent: "100"})

    assert "a comparação foi alterada em outra aba; recarregue antes de continuar" in errors_on(
             cs
           ).lock_version

    assert {:error, _} = Decisions.save_decision(scope, next, %{ready_price: "-1"})
    assert Decisions.get_decision(scope, project).ready_price == first.ready_price
    assert {:error, _} = Decisions.save_decision(scope, draft, %{})
  end

  test "references read land and exact built area without trusting submitted copies", %{
    user: user,
    scope: scope,
    project: project
  } do
    assert Decisions.references(scope, project) == %{
             area: Decimal.new("161.00"),
             land_price: nil,
             land_balance: nil,
             acquisition_status: :unknown,
             construction_budget: Money.new(64_411_471)
           }

    land = land_fixture(user, project)
    program = Programs.get_program(scope, project)
    {:ok, _} = Programs.save_program(scope, program, %{rooms: [%{name: "Sala", area: "12.55"}]})
    refs = Decisions.references(scope, project)
    assert Decimal.equal?(refs.area, "14.4325")
    assert refs.land_price == land.asking_price

    {:ok, _} =
      Decisions.save_decision(scope, Decisions.get_decision(scope, project), %{
        area: "1",
        land_price: "0",
        has_land: false
      })

    assert Decisions.references(scope, project) == %{refs | land_balance: land.asking_price}
  end

  test "rejects foreign and missing projects on read, references and write", %{
    scope: scope,
    project: project
  } do
    other = Scope.for_user(user_fixture())
    draft = Decisions.get_decision(scope, project)
    assert_raise Ecto.NoResultsError, fn -> Decisions.get_decision(other, project) end
    assert_raise Ecto.NoResultsError, fn -> Decisions.references(other, project) end
    assert_raise Ecto.NoResultsError, fn -> Decisions.save_decision(other, draft, %{}) end
    {:ok, saved} = Decisions.save_decision(scope, draft, %{})
    assert_raise Ecto.NoResultsError, fn -> Decisions.save_decision(other, saved, %{}) end

    assert_raise Ecto.NoResultsError, fn ->
      Decisions.save_decision(scope, %{draft | project_id: Ecto.UUID.generate()}, %{})
    end

    assert_raise Ecto.NoResultsError, fn ->
      Decisions.save_decision(scope, %{saved | id: Ecto.UUID.generate()}, %{})
    end
  end
end
