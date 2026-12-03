defmodule CasaEmDia.Decisions.DecisionTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  alias CasaEmDia.Decisions.Decision

  test "progressive blanks, money, booleans and every enum value are valid" do
    assert Decision.changeset(%Decision{}, %{}).valid?

    for condition <- [:good, :regular, :poor],
        tolerance <- [:low, :medium, :high],
        answer <- [true, false] do
      cs =
        Decision.changeset(%Decision{}, %{
          ready_price: "1800000.12",
          monthly_rent: "0",
          property_condition: condition,
          tolerance: tolerance,
          management_time: answer,
          has_land: answer,
          has_property: answer
        })

      assert cs.valid?
      assert cs.changes.ready_price == Money.new(180_000_012)
      assert cs.changes.monthly_rent == Money.new(0)
      assert cs.changes.has_property == answer
    end

    for field <- [
          :ready_price,
          :monthly_rent,
          :property_condition,
          :tolerance,
          :has_land,
          :has_property,
          :management_time
        ] do
      refute Decision.changeset(%Decision{}, %{field => "invalid"}).valid?
    end

    assert Decision.changeset(%Decision{}, %{ready_price: "21474836.47"}).valid?

    for field <- [:ready_price, :monthly_rent], value <- ["-0.01", "21474836.48"] do
      assert "informe um valor entre 0 e 21474836.47" in errors_on(
               Decision.changeset(%Decision{}, %{field => value})
             )[field]
    end
  end

  test "ignores ownership, locks and reference values; declares its parent association" do
    cs =
      Decision.changeset(%Decision{}, %{
        project_id: Ecto.UUID.generate(),
        lock_version: 999,
        area: "999",
        land_price: "1",
        id: Ecto.UUID.generate()
      })

    assert cs.changes == %{}
    assert Decision.__schema__(:association, :project).related == CasaEmDia.Projects.Project
    assert %Decision{}.lock_version == 1
    assert CasaEmDia.Projects.Project.__schema__(:association, :decision).related == Decision
  end

  test "database enforces uniqueness, enum strings, foreign keys, amount checks and cascade" do
    project = project_fixture(user_fixture())

    {:ok, decision} =
      Repo.insert(
        Decision.changeset(%Decision{project_id: project.id}, %{
          property_condition: "good",
          tolerance: "low"
        })
      )

    assert %{rows: [["good", "low"]]} =
             Repo.query!(
               "SELECT property_condition, tolerance FROM project_decisions WHERE id=$1",
               [Ecto.UUID.dump!(decision.id)]
             )

    assert {:error, cs} =
             Repo.insert(Decision.changeset(%Decision{project_id: project.id}, %{}),
               mode: :savepoint
             )

    assert "outro salvamento foi realizado; recarregue a página" in errors_on(cs).project_id

    assert {:error, cs} =
             Repo.insert(Decision.changeset(%Decision{project_id: Ecto.UUID.generate()}, %{}),
               mode: :savepoint
             )

    assert "does not exist" in errors_on(cs).project_id

    for clause <- [
          "ready_price=-1",
          "monthly_rent=-1",
          "property_condition='bad'",
          "tolerance='bad'",
          "project_id=NULL",
          "project_id='00000000-0000-0000-0000-000000000000'"
        ] do
      assert_raise Postgrex.Error, fn ->
        Repo.query!(
          "UPDATE project_decisions SET #{clause} WHERE id=$1",
          [Ecto.UUID.dump!(decision.id)],
          mode: :savepoint
        )
      end
    end

    assert_raise Ecto.ConstraintError, fn ->
      Repo.insert!(%Decision{project_id: project.id}, mode: :savepoint)
    end

    Repo.delete!(project)
    assert Repo.get(Decision, decision.id) == nil
  end
end
