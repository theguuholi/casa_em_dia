defmodule CasaEmDia.PlanningWorkflowTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Planning
  alias CasaEmDia.Planning.{Schedule, Stage}

  @moduletag :e2e

  test "owner plans, completes and reopens tasks; reload derives progress and dates without duplicate state" do
    user = user_fixture()
    scope = Scope.for_user(user)
    project = project_fixture(user)
    stranger = Scope.for_user(user_fixture())

    assert {:ok, schedule} =
             Planning.save_schedule(scope, project.id, %{start_date: ~D[2027-01-01]})

    assert schedule.template_applied_at == nil
    assert {:ok, initialized} = Planning.apply_template(scope, project.id)
    applied_at = initialized.template_applied_at
    assert %DateTime{} = applied_at
    assert length(initialized.stages) == 7
    assert {:ok, repeated} = Planning.apply_template(scope, project.id)
    assert repeated.template_applied_at == applied_at
    assert Enum.map(repeated.stages, & &1.id) == Enum.map(initialized.stages, & &1.id)

    design = hd(Planning.list_stages(scope, project.id))
    assert {:ok, blocked} = Planning.update_stage(scope, design, %{condition: :blocked})

    complete =
      Enum.reduce(blocked.checklist, blocked, fn item, latest ->
        assert {:ok, saved} = Planning.set_check(scope, latest, item.id, true)
        saved
      end)

    reloaded = Planning.get_stage!(scope, project.id, complete.id)
    assert Stage.progress(reloaded) == %{checked: 4, total: 4, status: :completed}
    assert reloaded.condition == :blocked
    assert reloaded.actual_start == nil and reloaded.actual_end == nil
    assert {:ok, reopened} = Planning.set_check(scope, reloaded, hd(reloaded.checklist).id, false)

    assert Stage.progress(Planning.get_stage!(scope, project.id, reopened.id)).status ==
             :in_progress

    assert {:error, _} = Planning.set_check(scope, reloaded, hd(reloaded.checklist).id, true)

    assert_raise Ecto.NoResultsError, fn ->
      Planning.set_check(stranger, reopened, hd(reopened.checklist).id, true)
    end

    stages = Planning.list_stages(scope, project.id)
    assert Schedule.period(stages).planned_end == ~D[2027-12-31]

    assert {:ok, _} =
             Planning.update_stage(scope, List.last(stages), %{planned_end: ~D[2028-02-29]})

    assert Schedule.period(Planning.list_stages(scope, project.id)).planned_end == ~D[2028-02-29]
    assert Planning.get_schedule(scope, project.id).start_date == ~D[2027-01-01]

    assert {:ok, _} =
             Planning.update_stage(scope, Planning.get_stage!(scope, project.id, reopened.id), %{
               planned_end: nil,
               condition: :active
             })

    assert Schedule.period(Planning.list_stages(scope, project.id)).planned_end == nil
    assert_raise Ecto.NoResultsError, fn -> Planning.get_schedule(stranger, project.id) end
  end
end
