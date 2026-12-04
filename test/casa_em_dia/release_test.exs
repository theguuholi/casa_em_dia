defmodule CasaEmDia.ReleaseTest do
  use ExUnit.Case, async: false

  defmodule MigrationRepo do
    use Ecto.Repo, otp_app: :casa_em_dia, adapter: Ecto.Adapters.Postgres
  end

  test "a fresh schema is migrated and subsequent startup is idempotent" do
    prefix = "release_test_#{System.unique_integer([:positive])}"
    repos = Application.fetch_env!(:casa_em_dia, :ecto_repos)

    config =
      CasaEmDia.Repo.config()
      |> Keyword.put(:pool, DBConnection.ConnectionPool)
      |> Keyword.put(:pool_size, 2)
      |> Keyword.put(:priv, "priv/repo")
      |> Keyword.put(:migration_default_prefix, prefix)
      |> Keyword.put(:migration_source, "#{prefix}_versions")

    Application.put_env(:casa_em_dia, MigrationRepo, config)
    Application.put_env(:casa_em_dia, :ecto_repos, [MigrationRepo])

    on_exit(fn ->
      Application.put_env(:casa_em_dia, :ecto_repos, repos)
      Application.delete_env(:casa_em_dia, MigrationRepo)
    end)

    start_supervised!(MigrationRepo)
    Ecto.Adapters.SQL.query!(MigrationRepo, ~s(CREATE SCHEMA "#{prefix}"))

    try do
      assert :ok = CasaEmDia.Release.migrate()

      assert %{
               rows: [
                 ["cities"],
                 ["land_checks"],
                 ["project_budgets"],
                 ["project_decisions"],
                 ["project_lands"],
                 ["project_programs"],
                 ["project_schedules"],
                 ["project_stages"],
                 ["projects"],
                 ["stage_dependencies"],
                 ["states"],
                 ["users"],
                 ["users_tokens"]
               ]
             } =
               Ecto.Adapters.SQL.query!(
                 MigrationRepo,
                 "SELECT table_name FROM information_schema.tables " <>
                   "WHERE table_schema = $1 AND table_name != '#{prefix}_versions' ORDER BY table_name",
                 [prefix]
               )

      assert %{rows: [["integer"], ["integer"], ["integer"], ["integer"]]} =
               Ecto.Adapters.SQL.query!(
                 MigrationRepo,
                 "SELECT data_type FROM information_schema.columns " <>
                   "WHERE table_schema = $1 AND table_name = 'project_lands' " <>
                   "AND column_name IN ('asking_price', 'market_reference_price', " <>
                   "'infrastructure_estimate', 'construction_base_estimate') ORDER BY column_name",
                 [prefix]
               )

      query = ~s(SELECT version FROM "#{prefix}_versions" ORDER BY version)
      assert %{rows: [_ | _] = versions} = Ecto.Adapters.SQL.query!(MigrationRepo, query)
      assert :ok = CasaEmDia.Release.migrate()
      assert %{rows: ^versions} = Ecto.Adapters.SQL.query!(MigrationRepo, query)

      assert [20_261_203_170_000, 20_261_203_160_000] =
               Ecto.Migrator.run(MigrationRepo, :down, step: 2, log: false)

      assert %{rows: [[0]]} =
               Ecto.Adapters.SQL.query!(
                 MigrationRepo,
                 "SELECT count(*) FROM information_schema.tables WHERE table_schema = $1 AND table_name IN ('project_schedules', 'project_stages', 'stage_dependencies')",
                 [prefix]
               )

      assert :ok = CasaEmDia.Release.migrate()
      assert %{rows: ^versions} = Ecto.Adapters.SQL.query!(MigrationRepo, query)
    after
      Ecto.Adapters.SQL.query!(MigrationRepo, ~s(DROP TABLE IF EXISTS "#{prefix}_versions"))
      Ecto.Adapters.SQL.query!(MigrationRepo, ~s(DROP SCHEMA "#{prefix}" CASCADE))
    end
  end
end
