defmodule CasaEmDia.BudgetsTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Budgets
  alias CasaEmDia.Budgets.Budget

  setup do
    user = user_fixture()
    %{scope: Scope.for_user(user), project: project_fixture(user)}
  end

  test "persists assumptions, rejects invalid values and protects concurrent saves", %{
    scope: scope,
    project: project
  } do
    draft = Budgets.get_budget(scope, project)
    assert draft.fee_per_m2 == Money.new(8000)

    {:ok, saved} =
      Budgets.save_budget(scope, draft, %{fee_per_m2: "90", foundation_percent: "7.25"})

    assert Budgets.get_budget(scope, project).id == saved.id
    {:ok, _} = Budgets.save_budget(scope, saved, %{legal_percent: "5"})
    assert {:error, stale} = Budgets.save_budget(scope, saved, %{legal_percent: "8"})
    assert errors_on(stale).lock_version
    assert {:error, duplicate} = Budgets.save_budget(scope, draft, %{})
    assert errors_on(duplicate).project_id

    for attrs <- [
          %{fee_per_m2: "-1"},
          %{fee_per_m2: "21474836.48"},
          %{fee_per_m2: ""},
          %{foundation_percent: "100.1"},
          %{legal_percent: "-1"},
          %{legal_percent: "0.12345"},
          %{work_type: "unknown"},
          %{property_age: "unknown"}
        ] do
      refute Budget.changeset(draft, attrs).valid?
    end

    assert Budget.changeset(draft, %{
             fee_per_m2: "0",
             foundation_percent: "0",
             legal_percent: "100"
           }).valid?

    assert Budgets.get_budget(scope, project).legal_percent == Decimal.new("5.0000")
  end

  test "uses current sources and enforces ownership for every entry point", %{
    scope: scope,
    project: project
  } do
    draft = Budgets.get_budget(scope, project)
    assert Decimal.equal?(Budgets.estimate(scope, project, draft).total, "64411470.7348")
    other = Scope.for_user(user_fixture())
    assert_raise Ecto.NoResultsError, fn -> Budgets.get_budget(other, project) end
    assert_raise Ecto.NoResultsError, fn -> Budgets.estimate(other, project, draft) end
    assert_raise Ecto.NoResultsError, fn -> Budgets.change_budget(other, draft, %{}) end
    {:ok, saved} = Budgets.save_budget(scope, draft, %{})
    assert_raise Ecto.NoResultsError, fn -> Budgets.save_budget(other, saved, %{}) end

    assert_raise Ecto.NoResultsError, fn ->
      Budgets.save_budget(scope, %{saved | id: Ecto.UUID.generate()}, %{})
    end
  end

  test "capital is optional and accepts zero but rejects negative or oversized amounts", %{
    scope: scope,
    project: project
  } do
    alias CasaEmDia.Projects

    for invalid <- ["-1", "21474836.48"] do
      assert {:error, cs} = Projects.update_project(scope, project, %{available_capital: invalid})
      assert errors_on(cs).available_capital
    end

    {:ok, zero} = Projects.update_project(scope, project, %{available_capital: "0"})
    assert zero.available_capital == Money.new(0)
    {:ok, empty} = Projects.update_project(scope, zero, %{available_capital: ""})
    assert empty.available_capital == nil
  end
end
