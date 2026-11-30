defmodule CasaEmDia.MoneyMigrationTest do
  use ExUnit.Case, async: false

  alias CasaEmDia.Repo.Migrations.ConvertLandAmountsToCents

  Code.require_file(
    "../../priv/repo/migrations/20261130220000_convert_land_amounts_to_cents.exs",
    __DIR__
  )

  defmodule MigrationRepo do
    use Ecto.Repo, otp_app: :casa_em_dia, adapter: Ecto.Adapters.Postgres
  end

  setup do
    prefix = "money_test_#{System.unique_integer([:positive])}"

    config =
      CasaEmDia.Repo.config()
      |> Keyword.put(:pool, DBConnection.ConnectionPool)
      |> Keyword.put(:pool_size, 2)

    Application.put_env(:casa_em_dia, MigrationRepo, config)
    start_supervised!(MigrationRepo)
    sql!(~s(CREATE SCHEMA "#{prefix}"))
    table = ~s("#{prefix}".project_lands)

    sql!("""
    CREATE TABLE #{table} (
      asking_price numeric(18,4), market_reference_price numeric(18,4),
      infrastructure_estimate numeric(18,4), construction_base_estimate numeric(18,4),
      area_m2 numeric(18,4) DEFAULT 300, slope_percent numeric(10,4) DEFAULT 2,
      containment_rate numeric(10,4),
      CONSTRAINT project_lands_valid_numbers CHECK (area_m2 > 0))
    """)

    on_exit(fn ->
      {:ok, repo} = MigrationRepo.start_link(config)
      sql!(~s(DROP SCHEMA "#{prefix}" CASCADE))
      Supervisor.stop(repo)
      Application.delete_env(:casa_em_dia, MigrationRepo)
    end)

    %{prefix: prefix, table: table}
  end

  test "converts populated decimal amounts to bigint cents and reverses without loss", ctx do
    sql!(
      "INSERT INTO #{ctx.table} (asking_price, market_reference_price, infrastructure_estimate) VALUES (320000.12, 999999999999, 0)"
    )

    assert :ok =
             Ecto.Migrator.up(MigrationRepo, 1, ConvertLandAmountsToCents,
               prefix: ctx.prefix,
               log: false
             )

    assert %{rows: [[32_000_012, 99_999_999_999_900, 0, nil]]} =
             sql!(
               "SELECT asking_price, market_reference_price, infrastructure_estimate, construction_base_estimate FROM #{ctx.table}"
             )

    assert %{rows: [["bigint"]]} = sql!("SELECT pg_typeof(asking_price)::text FROM #{ctx.table}")
    assert_raise Postgrex.Error, fn -> sql!("UPDATE #{ctx.table} SET asking_price = -1") end

    assert_raise Postgrex.Error, fn ->
      sql!("UPDATE #{ctx.table} SET asking_price = 99999999999901")
    end

    assert :ok =
             Ecto.Migrator.down(MigrationRepo, 1, ConvertLandAmountsToCents,
               prefix: ctx.prefix,
               log: false
             )

    assert %{rows: [[price, reference, zero, nil]]} =
             sql!(
               "SELECT asking_price, market_reference_price, infrastructure_estimate, construction_base_estimate FROM #{ctx.table}"
             )

    assert Decimal.equal?(price, "320000.12")
    assert Decimal.equal?(reference, "999999999999")
    assert Decimal.equal?(zero, 0)
  end

  test "refuses fractional cents and leaves original values unchanged", ctx do
    sql!("INSERT INTO #{ctx.table} (asking_price) VALUES (1.0001)")

    assert_raise Postgrex.Error, ~r/fractions of a cent/, fn ->
      Ecto.Migrator.up(MigrationRepo, 1, ConvertLandAmountsToCents,
        prefix: ctx.prefix,
        log: false
      )
    end

    assert %{rows: [[value, "numeric"]]} =
             sql!("SELECT asking_price, pg_typeof(asking_price)::text FROM #{ctx.table}")

    assert Decimal.equal?(value, "1.0001")
  end

  defp sql!(sql), do: Ecto.Adapters.SQL.query!(MigrationRepo, sql)
end
