defmodule CasaEmDia.Planning.StageTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  alias CasaEmDia.Planning.{CheckItem, Stage}

  test "required fields, enum values, intervals and ownership protection" do
    stage = %Stage{project_id: Ecto.UUID.generate(), position: 1}

    for condition <- [:active, :blocked, :not_applicable] do
      assert Stage.changeset(stage, %{name: "Obra", condition: condition}).valid?
    end

    for attrs <- [
          %{name: ""},
          %{name: String.duplicate("x", 121)},
          %{name: "A", position: 0},
          %{name: "A", condition: "unknown"},
          %{name: "A", planned_start: "invalid"},
          %{name: "A", checklist: [%{label: ""}]}
        ] do
      refute Stage.changeset(stage, attrs).valid?
    end

    for {first, last} <- [planned_start: :planned_end, actual_start: :actual_end] do
      assert Stage.changeset(stage, %{:name => "A", last => ~D[2027-01-01]}).valid?

      assert Stage.changeset(stage, %{
               :name => "A",
               first => ~D[2027-01-01],
               last => ~D[2027-01-01]
             }).valid?

      refute Stage.changeset(stage, %{
               :name => "A",
               first => ~D[2027-02-01],
               last => ~D[2027-01-01]
             }).valid?
    end

    changeset =
      Stage.changeset(stage, %{name: "  A  ", project_id: Ecto.UUID.generate(), lock_version: 999})

    assert changeset.changes.name == "A"
    refute Map.has_key?(changeset.changes, :project_id)
    refute Map.has_key?(changeset.changes, :lock_version)
    refute Stage.changeset(%Stage{}, %{name: "A"}).valid?
  end

  test "checklist progress is not physical progress, and explicit blocked/not-applicable states survive" do
    stage = %Stage{project_id: Ecto.UUID.generate(), position: 1, name: "A"}
    assert Stage.progress(stage) == %{checked: 0, total: 0, status: :not_started}

    assert Stage.progress(%{stage | checklist: [%CheckItem{checked: true}]}) == %{
             checked: 1,
             total: 1,
             status: :completed
           }

    for condition <- [:blocked, :not_applicable] do
      changeset =
        Stage.changeset(stage, %{condition: condition, checklist: [%{label: "A", checked: true}]})

      assert Ecto.Changeset.apply_changes(changeset).condition == condition
      assert Stage.progress(Ecto.Changeset.apply_changes(changeset)).status == :completed
    end

    changeset =
      Stage.changeset(stage, %{status: :completed, checklist: [%{label: "A", checked: false}]})

    refute Map.has_key?(changeset.changes, :status)
    assert Stage.progress(Ecto.Changeset.apply_changes(changeset)).status == :not_started
  end

  test "database constraints protect ordering, intervals, status, ownership and checklist shape" do
    project = project_fixture(user_fixture())

    {:ok, stage} =
      Repo.insert(Stage.changeset(%Stage{project_id: project.id}, %{name: "A", position: 1}))

    assert {:error, duplicate} =
             Repo.insert(
               Stage.changeset(%Stage{project_id: project.id}, %{name: "B", position: 1}),
               mode: :savepoint
             )

    assert errors_on(duplicate).position

    assert {:error, foreign} =
             Repo.insert(
               Stage.changeset(%Stage{project_id: Ecto.UUID.generate()}, %{name: "X", position: 1}),
               mode: :savepoint
             )

    assert errors_on(foreign).project_id

    for {field, value} <- [
          position: 0,
          planned_start: ~D[2028-01-01],
          actual_start: ~D[2028-01-01]
        ] do
      base = Ecto.Changeset.change(stage, planned_end: ~D[2027-01-01], actual_end: ~D[2027-01-01])

      assert_raise Ecto.ConstraintError, fn ->
        Repo.update(Ecto.Changeset.put_change(base, field, value), mode: :savepoint)
      end
    end

    assert_raise Postgrex.Error, fn ->
      Repo.query!(
        "UPDATE project_stages SET condition = 'invalid' WHERE id = $1",
        [Ecto.UUID.dump!(stage.id)],
        mode: :savepoint
      )
    end

    assert_raise Postgrex.Error, fn ->
      Repo.query!(
        "UPDATE project_stages SET checklist = '{}'::jsonb WHERE id = $1",
        [Ecto.UUID.dump!(stage.id)],
        mode: :savepoint
      )
    end
  end
end
