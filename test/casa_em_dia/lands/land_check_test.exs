defmodule CasaEmDia.Lands.LandCheckTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures
  alias CasaEmDia.Lands.LandCheck
  alias CasaEmDia.Lands.ProjectLand

  setup do
    user = user_fixture()
    project = project_fixture(user)
    land = land_fixture(user, project)
    %{user: user, project: project, land: land, check: hd(land.checks)}
  end

  test "requires a known key and answer and bounds notes", ctx do
    assert errors_on(LandCheck.changeset(%LandCheck{}, %{}, ctx.user.id)).key == [
             "can't be blank"
           ]

    for attrs <- [
          %{key: :invalid},
          %{key: :closing_costs, answer: nil},
          %{key: :closing_costs, answer: "invalid"},
          %{key: :closing_costs, notes: String.duplicate("x", 2001)}
        ] do
      refute LandCheck.changeset(%LandCheck{}, attrs, ctx.user.id).valid?
    end

    assert LandCheck.changeset(
             %LandCheck{},
             %{key: :closing_costs, notes: String.duplicate("x", 2000)},
             ctx.user.id
           ).valid?

    assert length(LandCheck.keys()) == 6
  end

  test "records trusted actor and time only when a response or observation changes", ctx do
    forged = %{
      key: :seller_records,
      id: Ecto.UUID.generate(),
      project_land_id: Ecto.UUID.generate(),
      answered_by_id: Ecto.UUID.generate(),
      answered_at: ~U[2000-01-01 00:00:00Z]
    }

    unchanged = LandCheck.changeset(ctx.check, forged, ctx.user.id)
    assert unchanged.changes == %{}
    changed = LandCheck.changeset(ctx.check, Map.merge(forged, %{answer: :yes}), ctx.user.id)
    assert changed.changes.answered_by_id == ctx.user.id
    assert DateTime.diff(DateTime.utc_now(), changed.changes.answered_at) in 0..2
    refute Map.has_key?(changed.changes, :key)
    notes = LandCheck.changeset(ctx.check, %{notes: "Referência"}, ctx.user.id)
    assert notes.changes.answered_by_id == ctx.user.id
  end

  test "all answers persist as strings and return as atoms", ctx do
    for answer <- Ecto.Enum.values(LandCheck, :answer) do
      current = Repo.get!(LandCheck, ctx.check.id)

      assert {:ok, updated} =
               current |> LandCheck.changeset(%{answer: answer}, ctx.user.id) |> Repo.update()

      assert updated.answer == answer

      assert %{rows: [[raw]]} =
               Repo.query!("SELECT answer FROM land_checks WHERE id = $1", [
                 Ecto.UUID.dump!(ctx.check.id)
               ])

      assert raw == Atom.to_string(answer)
    end
  end

  test "translates both foreign keys and uniqueness and rejects invalid direct writes", ctx do
    for {check, attrs, actor, field} <- [
          {%LandCheck{project_land_id: Ecto.UUID.generate()}, %{key: :closing_costs}, ctx.user.id,
           :project_land_id},
          {ctx.check, %{answer: :yes}, Ecto.UUID.generate(), :answered_by_id},
          {%LandCheck{project_land_id: ctx.land.id}, %{key: ctx.check.key}, ctx.user.id,
           :project_land_id}
        ] do
      changeset = LandCheck.changeset(check, attrs, actor)
      assert {:error, failed} = Repo.insert_or_update(changeset, mode: :savepoint)
      assert Map.has_key?(errors_on(failed), field)
    end

    for clause <- [
          "project_land_id = '00000000-0000-0000-0000-000000000000'",
          "answered_by_id = '00000000-0000-0000-0000-000000000000'",
          "key = NULL",
          "answer = NULL"
        ] do
      assert_raise Postgrex.Error, fn ->
        Repo.query!(
          "UPDATE land_checks SET #{clause} WHERE id = $1",
          [Ecto.UUID.dump!(ctx.check.id)],
          mode: :savepoint
        )
      end
    end

    second = Enum.at(ctx.land.checks, 1)

    assert_raise Postgrex.Error, fn ->
      Repo.query!(
        "UPDATE land_checks SET key = $1 WHERE id = $2",
        [Atom.to_string(ctx.check.key), Ecto.UUID.dump!(second.id)],
        mode: :savepoint
      )
    end
  end

  test "parent deletion cascades to dossier and checks", ctx do
    Repo.delete!(ctx.project)
    assert Repo.get(ProjectLand, ctx.land.id) == nil
    assert Repo.get(LandCheck, ctx.check.id) == nil
  end
end
