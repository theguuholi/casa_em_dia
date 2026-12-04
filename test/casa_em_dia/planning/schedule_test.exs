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

    refute Schedule.changeset(schedule, %{start_date: "invalid"}).valid?
    assert Schedule.changeset(schedule, %{start_date: ~D[2027-01-01]}).valid?

    assert Schedule.changeset(schedule, %{
             planned_start: ~D[2027-01-01],
             planned_end: ~D[2027-01-02],
             template_applied_at: ~U[2020-01-01 00:00:00Z]
           }).changes == %{}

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

    for attrs <- [[margin_percent: -1]] do
      assert_raise Ecto.ConstraintError, fn ->
        Repo.update(Ecto.Changeset.change(schedule, attrs), mode: :savepoint)
      end
    end
  end

  test "overall interval is derived and remains unknown when endpoints are missing" do
    alias CasaEmDia.Planning.Stage
    assert Schedule.period([]) == %{planned_start: nil, planned_end: nil}

    stages = [
      %Stage{planned_start: ~D[2027-01-01], planned_end: ~D[2027-04-30]},
      %Stage{planned_start: ~D[2027-03-01], planned_end: ~D[2027-12-31]}
    ]

    assert Schedule.period(stages) == %{
             planned_start: ~D[2027-01-01],
             planned_end: ~D[2027-12-31]
           }

    assert Schedule.period(stages ++ [%Stage{planned_start: ~D[2027-05-01]}]) == %{
             planned_start: ~D[2027-01-01],
             planned_end: nil
           }
  end
end
