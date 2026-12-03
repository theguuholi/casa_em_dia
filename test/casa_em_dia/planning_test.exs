defmodule CasaEmDia.PlanningTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Planning
  alias CasaEmDia.Planning.{Dependency, Schedule, Stage}

  setup do
    user = user_fixture()
    %{scope: Scope.for_user(user), project: project_fixture(user)}
  end

  test "reading never creates data; dates and household targets remain separate", %{
    scope: scope,
    project: project
  } do
    assert Planning.get_schedule(scope, project.id) == nil
    assert Planning.list_stages(scope, project.id) == []
    assert {:error, changeset} = Planning.save_schedule(scope, project.id, %{margin_percent: -1})
    assert errors_on(changeset).margin_percent

    assert {:ok, schedule} =
             Planning.save_schedule(scope, project.id, %{
               margin_percent: 20,
               project_id: Ecto.UUID.generate(),
               template_applied_at: ~U[2020-01-01 00:00:00Z]
             })

    assert schedule.project_id == project.id
    assert schedule.template_applied_at == nil
    assert schedule.start_date == nil
    assert %Ecto.Association.NotLoaded{} = schedule.stages

    assert {:ok, changed} =
             Planning.save_schedule(scope, project.id, %{
               start_date: ~D[2027-01-15]
             })

    assert changed.id == schedule.id
    assert changed.margin_percent == 20
    assert {:ok, initialized} = Planning.apply_template(scope, project.id)
    assert initialized.start_date == ~D[2027-01-15]
    assert hd(initialized.stages).planned_start == ~D[2027-01-15]

    assert CasaEmDia.Projects.get_project!(scope, project.id).target_months ==
             project.target_months
  end

  test "template is atomic, idempotent and preserves edits and deletions", %{
    scope: scope,
    project: project
  } do
    assert {:ok, schedule} = Planning.apply_template(scope, project.id)
    assert %DateTime{} = schedule.template_applied_at
    assert length(schedule.stages) == 7
    assert length(schedule.dependencies) == 6

    assert Enum.all?(
             schedule.stages,
             &(&1.planned_start == nil and &1.actual_start == nil and
                 Stage.progress(&1).status == :not_started)
           )

    stage = hd(schedule.stages)

    assert {:ok, edited} =
             Planning.update_stage(scope, stage, %{name: "Projeto executivo", position: 88})

    assert edited.position == 1
    assert {:ok, _} = Planning.delete_stage(scope, List.last(schedule.stages))
    assert {:ok, repeated} = Planning.apply_template(scope, project.id, ~D[2030-01-01])
    assert repeated.id == schedule.id
    assert length(repeated.stages) == 6
    assert hd(repeated.stages).name == "Projeto executivo"
    assert repeated.start_date == nil
    assert length(repeated.dependencies) == 5
  end

  test "explicit start generates overlapping proposed dates, never actual dates", %{
    scope: scope,
    project: project
  } do
    assert {:ok, schedule} = Planning.apply_template(scope, project.id, ~D[2027-01-01])
    assert schedule.start_date == ~D[2027-01-01]
    assert Schedule.period(schedule.stages).planned_end == ~D[2027-12-31]
    [design, foundation | _] = schedule.stages
    assert design.planned_end == ~D[2027-04-30]
    assert foundation.planned_start == ~D[2027-03-01]
    assert Enum.all?(schedule.stages, &is_nil(&1.actual_end))
    assert Enum.any?(schedule.dependencies, &(&1.kind == :start_to_start))
    assert {:ok, same} = Planning.apply_template(scope, project.id)
    assert Enum.map(same.stages, & &1.id) == Enum.map(schedule.stages, & &1.id)
  end

  test "custom stages have deterministic ordering and reject invalid or stale mutations", %{
    scope: scope,
    project: project
  } do
    assert {:error, _} = Planning.create_stage(scope, project.id, %{name: ""})
    assert {:ok, a} = Planning.create_stage(scope, project.id, %{name: "A", position: 20})
    assert {:ok, b} = Planning.create_stage(scope, project.id, %{name: "B"})
    assert {a.position, b.position} == {1, 2}
    assert {:error, :stages_already_exist} = Planning.apply_template(scope, project.id)
    assert Planning.get_schedule(scope, project.id) == nil
    assert {:error, :invalid_order} = Planning.reorder_stages(scope, project.id, [a.id, a.id])
    assert {:error, :invalid_order} = Planning.reorder_stages(scope, project.id, [a.id])
    assert {:ok, [first, second]} = Planning.reorder_stages(scope, project.id, [b.id, a.id])
    assert {first.id, first.position, second.id, second.position} == {b.id, 1, a.id, 2}
    assert {:error, stale} = Planning.update_stage(scope, a, %{name: "lost edit"})
    assert errors_on(stale).lock_version
    assert {:error, _} = Planning.delete_stage(scope, a)

    assert {:ok, updated} =
             Planning.update_stage(scope, second, %{
               name: "Novo nome",
               actual_start: ~D[2026-01-01],
               actual_end: ~D[2026-02-01]
             })

    assert updated.actual_end == ~D[2026-02-01]
    assert {:error, _} = Planning.update_stage(scope, updated, %{actual_end: ~D[2025-01-01]})
    assert {:ok, _} = Planning.delete_stage(scope, first)
    assert Enum.map(Planning.list_stages(scope, project.id), & &1.id) == [a.id]
  end

  test "checklists derive completion, reopen, preserve dates and reject stale checks", %{
    scope: scope,
    project: project
  } do
    {:ok, stage} =
      Planning.create_stage(scope, project.id, %{
        name: "Projeto",
        checklist: [%{label: "Executivo"}, %{label: "Compatibilização"}]
      })

    [a, b] = stage.checklist
    assert {:ok, partial} = Planning.set_check(scope, stage, a.id, true)
    assert Stage.progress(partial).status == :in_progress
    assert {:error, _} = Planning.set_check(scope, stage, b.id, true)
    assert {:ok, complete} = Planning.set_check(scope, partial, b.id, true)
    assert Stage.progress(complete).status == :completed
    assert complete.actual_start == nil and complete.actual_end == nil
    assert {:ok, reopened} = Planning.set_check(scope, complete, a.id, false)
    assert Stage.progress(reopened).status == :in_progress

    assert {:error, :item_not_found} =
             Planning.set_check(scope, reopened, Ecto.UUID.generate(), true)

    assert Stage.progress(Planning.get_stage!(scope, project.id, stage.id)).status == :in_progress
  end

  test "graph rejects self, indirect and concurrent-style reverse edges but permits parallel stages",
       %{scope: scope, project: project} do
    {:ok, a} = Planning.create_stage(scope, project.id, %{name: "A"})
    {:ok, b} = Planning.create_stage(scope, project.id, %{name: "B"})
    {:ok, c} = Planning.create_stage(scope, project.id, %{name: "C"})

    assert {:ok, ab} =
             Planning.add_dependency(scope, project.id, a.id, b.id, %{kind: :start_to_start})

    assert {:error, duplicate} = Planning.add_dependency(scope, project.id, a.id, b.id)
    assert errors_on(duplicate).predecessor_id
    assert {:ok, _} = Planning.add_dependency(scope, project.id, b.id, c.id)
    assert {:error, :cycle} = Planning.add_dependency(scope, project.id, c.id, a.id)
    assert {:error, :cycle} = Planning.add_dependency(scope, project.id, a.id, a.id)

    assert {:error, _} =
             Planning.add_dependency(scope, project.id, a.id, c.id, %{kind: "unknown"})

    assert {:ok, _} = Planning.remove_dependency(scope, project.id, ab.id)
    assert {:ok, _} = Planning.add_dependency(scope, project.id, b.id, a.id)
  end

  test "graph traversal terminates even if existing data contains a cycle outside the target", %{
    scope: scope,
    project: project
  } do
    stages =
      for name <- ~w(A B C), do: elem(Planning.create_stage(scope, project.id, %{name: name}), 1)

    [a, b, c] = stages
    Repo.insert!(%Dependency{project_id: project.id, predecessor_id: a.id, successor_id: b.id})
    Repo.insert!(%Dependency{project_id: project.id, predecessor_id: b.id, successor_id: a.id})
    assert {:ok, _} = Planning.add_dependency(scope, project.id, c.id, a.id)
  end

  test "all operations reject another owner's project and foreign stage or edge IDs", %{
    scope: scope,
    project: project
  } do
    other = user_fixture()
    other_scope = Scope.for_user(other)
    foreign = project_fixture(other)
    {:ok, stage} = Planning.create_stage(scope, project.id, %{name: "A"})
    {:ok, second} = Planning.create_stage(scope, project.id, %{name: "B"})
    {:ok, edge} = Planning.add_dependency(scope, project.id, stage.id, second.id)
    {:ok, foreign_stage} = Planning.create_stage(other_scope, foreign.id, %{name: "Privado"})

    operations = [
      fn -> Planning.get_schedule(other_scope, project.id) end,
      fn -> Planning.save_schedule(other_scope, project.id, %{}) end,
      fn -> Planning.list_stages(other_scope, project.id) end,
      fn -> Planning.get_stage!(scope, project.id, foreign_stage.id) end,
      fn -> Planning.create_stage(other_scope, project.id, %{name: "X"}) end,
      fn -> Planning.update_stage(other_scope, stage, %{name: "X"}) end,
      fn -> Planning.delete_stage(other_scope, stage) end,
      fn -> Planning.set_check(other_scope, stage, Ecto.UUID.generate(), true) end,
      fn -> Planning.reorder_stages(other_scope, project.id, [stage.id]) end,
      fn -> Planning.add_dependency(scope, project.id, stage.id, foreign_stage.id) end,
      fn -> Planning.remove_dependency(other_scope, project.id, edge.id) end,
      fn -> Planning.remove_dependency(scope, project.id, Ecto.UUID.generate()) end,
      fn -> Planning.apply_template(other_scope, project.id) end
    ]

    for operation <- operations, do: assert_raise(Ecto.NoResultsError, operation)
    assert Planning.get_stage!(scope, project.id, stage.id).name == "A"
    assert length(Planning.list_stages(scope, project.id)) == 2
  end
end
