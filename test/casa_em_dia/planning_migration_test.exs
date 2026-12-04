defmodule CasaEmDia.PlanningMigrationTest do
  use ExUnit.Case, async: false
  alias Ecto.Adapters.SQL

  defmodule MigrationRepo do
    use Ecto.Repo, otp_app: :casa_em_dia, adapter: Ecto.Adapters.Postgres
  end

  test "migration preserves checklist and independent conditions, start reference and template marker" do
    prefix = "planning_migration_#{System.unique_integer([:positive])}"

    config =
      CasaEmDia.Repo.config()
      |> Keyword.put(:pool, DBConnection.ConnectionPool)
      |> Keyword.put(:pool_size, 2)

    Application.put_env(:casa_em_dia, MigrationRepo, config)
    on_exit(fn -> Application.delete_env(:casa_em_dia, MigrationRepo) end)
    start_supervised!(MigrationRepo)
    SQL.query!(MigrationRepo, ~s(CREATE SCHEMA "#{prefix}"))
    schema = ~s("#{prefix}")
    module = CasaEmDia.Repo.Migrations.SimplifyProjectPlanning

    unless Code.ensure_loaded?(module),
      do: Code.require_file("priv/repo/migrations/20261203170000_simplify_project_planning.exs")

    try do
      SQL.query!(
        MigrationRepo,
        "CREATE TABLE #{schema}.project_schedules (id integer PRIMARY KEY, planned_start date, planned_end date, template_version integer NOT NULL DEFAULT 0, updated_at timestamp NOT NULL, CONSTRAINT project_schedules_dates CHECK (planned_end >= planned_start))"
      )

      SQL.query!(
        MigrationRepo,
        "CREATE TABLE #{schema}.project_stages (id integer PRIMARY KEY, status text NOT NULL, checklist jsonb NOT NULL, CONSTRAINT project_stages_status CHECK (status IN ('not_started','in_progress','blocked','completed','not_applicable')))"
      )

      SQL.query!(
        MigrationRepo,
        "INSERT INTO #{schema}.project_schedules VALUES (1,'2027-01-01','2027-12-31',1,'2026-12-03 12:00:00'), (2,NULL,NULL,0,'2026-12-03 12:00:00')"
      )

      for {id, status, checks} <- [
            {1, "blocked", [%{checked: true}]},
            {2, "not_applicable", []},
            {3, "completed", [%{checked: true}]},
            {4, "in_progress", [%{checked: true}, %{checked: false}]},
            {5, "not_started", []},
            {6, "not_started", [%{checked: false}]}
          ] do
        SQL.query!(MigrationRepo, "INSERT INTO #{schema}.project_stages VALUES ($1,$2,$3)", [
          id,
          status,
          checks
        ])
      end

      assert :ok =
               Ecto.Migrator.up(MigrationRepo, 20_261_203_170_000, module,
                 prefix: prefix,
                 log: false
               )

      assert %{rows: [[~D[2027-01-01], ~N[2026-12-03 12:00:00]], [nil, nil]]} =
               SQL.query!(
                 MigrationRepo,
                 "SELECT start_date, template_applied_at FROM #{schema}.project_schedules ORDER BY id"
               )

      assert %{
               rows: [
                 ["blocked"],
                 ["not_applicable"],
                 ["active"],
                 ["active"],
                 ["active"],
                 ["active"]
               ]
             } =
               SQL.query!(
                 MigrationRepo,
                 "SELECT condition FROM #{schema}.project_stages ORDER BY id"
               )

      assert %{rows: [[[%{"checked" => true}]]]} =
               SQL.query!(
                 MigrationRepo,
                 "SELECT checklist FROM #{schema}.project_stages WHERE id = 3"
               )

      assert :ok =
               Ecto.Migrator.down(MigrationRepo, 20_261_203_170_000, module,
                 prefix: prefix,
                 log: false
               )

      assert %{
               rows: [
                 ["blocked"],
                 ["not_applicable"],
                 ["completed"],
                 ["in_progress"],
                 ["not_started"],
                 ["not_started"]
               ]
             } =
               SQL.query!(
                 MigrationRepo,
                 "SELECT status FROM #{schema}.project_stages ORDER BY id"
               )

      assert %{rows: [[1], [0]]} =
               SQL.query!(
                 MigrationRepo,
                 "SELECT template_version FROM #{schema}.project_schedules ORDER BY id"
               )

      assert :ok =
               Ecto.Migrator.up(MigrationRepo, 20_261_203_170_000, module,
                 prefix: prefix,
                 log: false
               )
    after
      SQL.query!(MigrationRepo, "DROP SCHEMA #{schema} CASCADE")
    end
  end
end
