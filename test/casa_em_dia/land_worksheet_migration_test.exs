defmodule CasaEmDia.LandWorksheetMigrationTest do
  use ExUnit.Case, async: false
  alias CasaEmDia.Repo.Migrations.AlignLandWorksheet

  Code.require_file("../../priv/repo/migrations/20261130230000_align_land_worksheet.exs", __DIR__)

  defmodule MigrationRepo do
    use Ecto.Repo, otp_app: :casa_em_dia, adapter: Ecto.Adapters.Postgres
  end

  test "maps compatible inputs, keeps old answers separate and rolls back without losing legacy data" do
    prefix = "worksheet_test_#{System.unique_integer([:positive])}"
    config = CasaEmDia.Repo.config() |> Keyword.put(:pool, DBConnection.ConnectionPool)
    Application.put_env(:casa_em_dia, MigrationRepo, config)
    start_supervised!(MigrationRepo)
    sql!(~s(CREATE SCHEMA "#{prefix}"))
    land = ~s("#{prefix}".project_lands)
    checks = ~s("#{prefix}".land_checks)

    try do
      sql!(
        "CREATE TABLE #{land} (id integer, water_availability text, sewage_availability text, property_type text, solar_orientation text)"
      )

      sql!("CREATE TABLE #{checks} (answer text, notes text)")

      sql!(
        "INSERT INTO #{land} VALUES (1, 'available', 'available', 'condominium', 'east'), (2, 'unavailable', 'available', 'urban', 'northeast'), (3, 'unknown', 'unknown', 'rural', 'north')"
      )

      sql!("INSERT INTO #{checks} VALUES ('yes', 'Legacy evidence')")

      assert :ok =
               Ecto.Migrator.up(MigrationRepo, 1, AlignLandWorksheet, prefix: prefix, log: false)

      assert %{
               rows: [
                 ["yes", "condominium", "east"],
                 ["no", "unknown", "unknown"],
                 ["unknown", "unknown", "north"]
               ]
             } =
               sql!(
                 "SELECT network_available, worksheet_property_type, worksheet_solar_orientation FROM #{land} ORDER BY id"
               )

      assert %{rows: [["yes", "pending", "Legacy evidence"]]} =
               sql!("SELECT answer, worksheet_answer, notes FROM #{checks}")

      assert :ok =
               Ecto.Migrator.down(MigrationRepo, 1, AlignLandWorksheet,
                 prefix: prefix,
                 log: false
               )

      assert %{rows: [["condominium"], ["urban"], ["rural"]]} =
               sql!("SELECT property_type FROM #{land} ORDER BY id")

      assert %{rows: [["yes", "Legacy evidence"]]} = sql!("SELECT answer, notes FROM #{checks}")
    after
      sql!(~s(DROP SCHEMA "#{prefix}" CASCADE))
      Application.delete_env(:casa_em_dia, MigrationRepo)
    end
  end

  defp sql!(sql), do: Ecto.Adapters.SQL.query!(MigrationRepo, sql)
end
