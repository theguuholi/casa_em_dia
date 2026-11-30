defmodule CasaEmDia.LandsTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Lands
  alias CasaEmDia.Lands.LandCheck

  setup do
    user = user_fixture()
    %{user: user, scope: Scope.for_user(user), project: project_fixture(user)}
  end

  describe "owned dossier lifecycle" do
    test "creates six pending checks, preserves unknown inputs and updates answers", ctx do
      assert Lands.get_land(ctx.scope, ctx.project.id) == nil
      assert {:ok, land} = Lands.create_land(ctx.scope, ctx.project.id, %{area_m2: "300"})
      assert length(land.checks) == 6
      assert Enum.all?(land.checks, &(&1.answer == :pending and is_nil(&1.answered_at)))
      assert land.asking_price == nil
      assert land.analysis_version == "v1"
      attrs = %{checks: Enum.map(land.checks, &%{id: &1.id, answer: :yes, notes: "Conferido"})}
      assert {:ok, updated} = Lands.update_land(ctx.scope, ctx.project.id, attrs)
      assert Enum.all?(updated.checks, &(&1.answer == :yes and &1.answered_by_id == ctx.user.id))
      assert length(Lands.get_land(ctx.scope, ctx.project.id).checks) == 6
      assert Lands.change_land(ctx.scope, ctx.project.id, %{}).valid?
    end

    test "builds a fresh form and rejects missing dossiers and invalid inputs", ctx do
      changeset = Lands.change_land(ctx.scope, ctx.project.id, %{})
      refute changeset.valid?
      assert Enum.map(changeset.data.checks, & &1.key) == LandCheck.keys()

      assert_raise Ecto.NoResultsError, fn ->
        Lands.update_land(ctx.scope, ctx.project.id, %{})
      end

      assert {:error, changeset} = Lands.create_land(ctx.scope, ctx.project.id, %{area_m2: 0})
      assert errors_on(changeset).area_m2
      assert Lands.get_land(ctx.scope, ctx.project.id) == nil
    end

    test "enforces one dossier per project and ignores forged ownership or outputs", ctx do
      attrs =
        land_attributes(%{project_id: Ecto.UUID.generate(), analysis_version: "forged", total: 1})

      assert {:ok, land} = Lands.create_land(ctx.scope, ctx.project.id, attrs)
      assert land.project_id == ctx.project.id
      assert land.analysis_version == "v1"
      assert {:error, changeset} = Lands.create_land(ctx.scope, ctx.project.id, land_attributes())
      assert errors_on(changeset).project_id == ["este projeto já possui uma ficha de terreno"]
    end

    test "rejects other owners and missing or malformed project IDs at every entry point", ctx do
      other = project_fixture(user_fixture())

      for id <- [other.id, Ecto.UUID.generate(), "invalid"] do
        assert_raise Ecto.NoResultsError, fn -> Lands.get_land(ctx.scope, id) end
        assert_raise Ecto.NoResultsError, fn -> Lands.change_land(ctx.scope, id, %{}) end

        assert_raise Ecto.NoResultsError, fn ->
          Lands.create_land(ctx.scope, id, land_attributes())
        end

        assert_raise Ecto.NoResultsError, fn -> Lands.update_land(ctx.scope, id, %{}) end
      end
    end

    test "rolls back invalid nested answers without changing the dossier", ctx do
      land = land_fixture(ctx.user, ctx.project)

      attrs = %{
        asking_price: "1",
        checks: Enum.map(land.checks, &%{id: &1.id, answer: "invalid"})
      }

      assert {:error, _} = Lands.update_land(ctx.scope, ctx.project.id, attrs)
      assert Lands.get_land(ctx.scope, ctx.project.id).asking_price == Money.new(30_000_000, :BRL)
    end
  end
end
