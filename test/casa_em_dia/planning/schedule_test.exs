defmodule CasaEmDia.Planning.ScheduleTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  alias CasaEmDia.Planning.Schedule

  test "allows missing dates and validates margin boundaries and interval" do
    schedule = %Schedule{project_id: Ecto.UUID.generate()}

    for margin <- [0, 100],
        do: assert(Schedule.changeset(schedule, %{margin_percent: margin}).valid?)

    for margin <- [-1, 101, nil],
        do: refute(Schedule.changeset(schedule, %{margin_percent: margin}).valid?)

    refute Schedule.changeset(schedule, %{
             planned_start: ~D[2027-02-01],
             planned_end: ~D[2027-01-01]
           }).valid?

    refute Schedule.changeset(schedule, %{planned_start: "invalid"}).valid?
    assert Schedule.changeset(schedule, %{planned_end: ~D[2027-01-01]}).valid?
    refute Schedule.changeset(%Schedule{}, %{}).valid?
  end

  test "database enforces one schedule per project, ownership, dates and margin" do
    project = project_fixture(user_fixture())
    {:ok, schedule} = Repo.insert(Schedule.changeset(%Schedule{project_id: project.id}, %{}))

    assert {:error, duplicate} =
             Repo.insert(Schedule.changeset(%Schedule{project_id: project.id}, %{}),
               mode: :savepoint
             )

    assert errors_on(duplicate).project_id

    assert {:error, _} =
             Repo.insert(Schedule.changeset(%Schedule{project_id: Ecto.UUID.generate()}, %{}),
               mode: :savepoint
             )

    for attrs <- [
          [margin_percent: -1],
          [planned_start: ~D[2028-01-01], planned_end: ~D[2027-01-01]]
        ] do
      assert_raise Ecto.ConstraintError, fn ->
        Repo.update(Ecto.Changeset.change(schedule, attrs), mode: :savepoint)
      end
    end
  end
end
