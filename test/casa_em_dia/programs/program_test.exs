defmodule CasaEmDia.Programs.ProgramTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  alias CasaEmDia.Programs.Program
  alias CasaEmDia.Programs.Room
  alias CasaEmDia.Projects.Project

  test "validates construction types and ignores ownership, revision and derived totals" do
    for typology <- [:integrated, :traditional, :two_storey],
        do: assert(Program.changeset(%Program{}, %{typology: typology}).valid?)

    for typology <- [nil, "", "invalid"],
        do: refute(Program.changeset(%Program{}, %{typology: typology}).valid?)

    changeset =
      Program.changeset(%Program{}, %{
        project_id: Ecto.UUID.generate(),
        lock_version: 99,
        built: 999,
        id: Ecto.UUID.generate()
      })

    assert changeset.changes == %{}
    assert Program.__schema__(:association, :project).related == Project
    assert Program.__schema__(:embed, :rooms).related == Room
  end

  test "stores string enums in JSONB, keeps order and rejects duplicate room identifiers" do
    project = project_fixture(user_fixture())
    room = %{id: Ecto.UUID.generate(), name: "Quarto", priority: "wish", area: "10.25"}

    {:ok, program} =
      %Program{project_id: project.id}
      |> Program.changeset(%{rooms: [room, %{name: "Banheiro"}]})
      |> Repo.insert()

    loaded = Repo.get!(Program, program.id)
    assert [%{name: "Quarto", priority: :wish}, %{name: "Banheiro"}] = loaded.rooms

    assert %{rows: [["integrated", "wish"]]} =
             Repo.query!(
               "SELECT typology, rooms->0->>'priority' FROM project_programs WHERE id = $1",
               [Ecto.UUID.dump!(program.id)]
             )

    refute Program.changeset(loaded, %{rooms: [room, room]}).valid?
  end

  test "database protects uniqueness, ownership, typology and JSON shape and cascades deletion" do
    project = project_fixture(user_fixture())
    {:ok, program} = %Program{project_id: project.id} |> Program.changeset(%{}) |> Repo.insert()

    assert {:error, duplicate} =
             %Program{project_id: project.id}
             |> Program.changeset(%{})
             |> Repo.insert(mode: :savepoint)

    assert errors_on(duplicate).project_id

    assert {:error, missing} =
             %Program{project_id: Ecto.UUID.generate()}
             |> Program.changeset(%{})
             |> Repo.insert(mode: :savepoint)

    assert errors_on(missing).project_id

    for clause <- [
          "typology = 'invalid'",
          "typology = NULL",
          "rooms = '{}'::jsonb",
          "rooms = NULL",
          "project_id = '00000000-0000-0000-0000-000000000000'"
        ] do
      assert_raise Postgrex.Error, fn ->
        Repo.query!(
          "UPDATE project_programs SET #{clause} WHERE id = $1",
          [Ecto.UUID.dump!(program.id)],
          mode: :savepoint
        )
      end
    end

    Repo.delete!(project)
    refute Repo.get(Program, program.id)
  end
end
