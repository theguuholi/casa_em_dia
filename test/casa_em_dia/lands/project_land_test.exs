defmodule CasaEmDia.Lands.ProjectLandTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures
  alias CasaEmDia.Lands.LandCheck
  alias CasaEmDia.Lands.ProjectLand

  setup do
    user = user_fixture()
    project = project_fixture(user)

    land = %ProjectLand{
      project_id: project.id,
      checks: Enum.map(LandCheck.keys(), &%LandCheck{key: &1})
    }

    %{user: user, project: project, land: land}
  end

  test "requires area and enum choices, preserving defaults", ctx do
    assert ProjectLand.changeset(ctx.land, land_attributes(), ctx.user.id).valid?

    for field <- [
          :area_m2,
          :property_type,
          :solar_orientation,
          :water_availability,
          :sewage_availability,
          :individual_registration
        ] do
      changeset = ProjectLand.changeset(ctx.land, land_attributes(%{field => nil}), ctx.user.id)
      assert "can't be blank" in Map.fetch!(errors_on(changeset), field)
    end

    assert %ProjectLand{}.analysis_version == "v1"
    assert ProjectLand.__schema__(:association, :checks).related == LandCheck
  end

  test "rejects invalid enums, dates, lengths, bounds and excessive precision", ctx do
    invalid = [
      area_m2: 0,
      area_m2: 1_000_000_001,
      slope_percent: -1,
      slope_percent: 1001,
      containment_rate: -1,
      containment_rate: 101,
      market_reference_date: "invalid",
      market_reference_source: String.duplicate("x", 301),
      notes: String.duplicate("x", 5001)
    ]

    amounts =
      for field <- [
            :asking_price,
            :market_reference_price,
            :infrastructure_estimate,
            :construction_base_estimate
          ],
          value <- [-1, 1_000_000_000_000],
          do: {field, value}

    enums =
      for field <- [
            :property_type,
            :solar_orientation,
            :water_availability,
            :sewage_availability,
            :individual_registration
          ],
          do: {field, "invalid"}

    decimals =
      for field <- [
            :area_m2,
            :slope_percent,
            :containment_rate,
            :asking_price,
            :market_reference_price,
            :infrastructure_estimate,
            :construction_base_estimate
          ],
          do: {field, "1.00001"}

    for {field, value} <- invalid ++ amounts ++ enums ++ decimals do
      changeset = ProjectLand.changeset(ctx.land, land_attributes(%{field => value}), ctx.user.id)

      assert Map.has_key?(errors_on(changeset), field),
             "expected #{field} to reject #{inspect(value)}"
    end

    assert ProjectLand.changeset(
             ctx.land,
             land_attributes(%{
               area_m2: "0.0001",
               slope_percent: 1000,
               containment_rate: 100,
               asking_price: 999_999_999_999,
               market_reference_source: String.duplicate("x", 300),
               notes: String.duplicate("x", 5000)
             }),
             ctx.user.id
           ).valid?
  end

  test "requires the exact six checks and rejects duplicate or missing keys", ctx do
    for keys <- [[], [:closing_costs], List.duplicate(:closing_costs, 6)] do
      attrs = land_attributes(%{checks: Enum.map(keys, &%{key: &1})})
      changeset = ProjectLand.changeset(ctx.land, attrs, ctx.user.id)
      refute changeset.valid?
      assert errors_on(changeset).checks
    end

    attrs =
      land_attributes(%{checks: Enum.map(LandCheck.keys(), &%{key: &1, answer: :not_applicable})})

    assert ProjectLand.changeset(ctx.land, attrs, ctx.user.id).valid?
  end

  test "loads monetary fields as BRL Money and stores cents, including localized input", ctx do
    attrs =
      land_attributes(%{
        asking_price: "320.000,12",
        market_reference_price: "R$ 350.000,00",
        infrastructure_estimate: Money.new(123, :BRL),
        construction_base_estimate: "500000.50"
      })

    {:ok, inserted} = ctx.land |> ProjectLand.changeset(attrs, ctx.user.id) |> Repo.insert()
    loaded = Repo.get!(ProjectLand, inserted.id)

    for {field, cents} <- [
          asking_price: 32_000_012,
          market_reference_price: 35_000_000,
          infrastructure_estimate: 123,
          construction_base_estimate: 50_000_050
        ] do
      assert Map.fetch!(loaded, field) == Money.new(cents, :BRL)

      assert %{rows: [[^cents]]} =
               Repo.query!("SELECT #{field} FROM project_lands WHERE id = $1", [
                 Ecto.UUID.dump!(inserted.id)
               ])

      invalid =
        ProjectLand.changeset(
          ctx.land,
          land_attributes(%{field => Money.new(100, :USD)}),
          ctx.user.id
        )

      refute invalid.valid?
    end
  end

  test "ignores trusted identifiers, version and calculated outputs", ctx do
    changeset =
      ProjectLand.changeset(
        ctx.land,
        land_attributes(%{
          id: Ecto.UUID.generate(),
          project_id: Ecto.UUID.generate(),
          analysis_version: "v2",
          total: 0
        }),
        ctx.user.id
      )

    for field <- [:id, :project_id, :analysis_version, :total],
        do: refute(Map.has_key?(changeset.changes, field))
  end

  test "persists all enum choices as strings and reloads atoms", ctx do
    land = land_fixture(ctx.user, ctx.project)

    for field <- [
          :property_type,
          :solar_orientation,
          :water_availability,
          :sewage_availability,
          :individual_registration
        ],
        value <- Ecto.Enum.values(ProjectLand, field) do
      assert {:ok, _} =
               land
               |> Repo.reload!()
               |> Repo.preload(:checks)
               |> ProjectLand.changeset(%{field => value}, ctx.user.id)
               |> Repo.update()

      assert Map.fetch!(Repo.get!(ProjectLand, land.id), field) == value

      assert %{rows: [[raw]]} =
               Repo.query!("SELECT #{field} FROM project_lands WHERE id = $1", [
                 Ecto.UUID.dump!(land.id)
               ])

      assert raw == Atom.to_string(value)
    end
  end

  test "database constraints reject invalid direct writes and translate errors", ctx do
    land = land_fixture(ctx.user, ctx.project)

    for clause <- [
          "area_m2 = 0",
          "slope_percent = -1",
          "containment_rate = 101",
          "asking_price = -1",
          "market_reference_price = -1",
          "infrastructure_estimate = -1",
          "construction_base_estimate = -1",
          "area_m2 = NULL",
          "project_id = '00000000-0000-0000-0000-000000000000'"
        ] do
      assert_raise Postgrex.Error, fn ->
        Repo.query!(
          "UPDATE project_lands SET #{clause} WHERE id = $1",
          [Ecto.UUID.dump!(land.id)],
          mode: :savepoint
        )
      end
    end

    changeset =
      ProjectLand.changeset(
        %{ctx.land | project_id: Ecto.UUID.generate()},
        land_attributes(),
        ctx.user.id
      )

    assert {:error, failed} = Repo.insert(changeset, mode: :savepoint)
    assert "does not exist" in errors_on(failed).project_id

    changeset =
      land
      |> ProjectLand.changeset(%{}, ctx.user.id)
      |> Ecto.Changeset.put_change(:area_m2, Decimal.new(0))

    assert {:error, failed} = Repo.update(changeset, mode: :savepoint)
    assert "is invalid" in errors_on(failed).area_m2
    other = project_fixture(ctx.user)
    other_land = land_fixture(ctx.user, other)

    assert_raise Postgrex.Error, fn ->
      Repo.query!(
        "UPDATE project_lands SET project_id = $1 WHERE id = $2",
        [Ecto.UUID.dump!(ctx.project.id), Ecto.UUID.dump!(other_land.id)],
        mode: :savepoint
      )
    end
  end
end
