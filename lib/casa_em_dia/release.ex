defmodule CasaEmDia.Release do
  @moduledoc """
  Runs migrations and imports the bundled IBGE catalog before starting the web server.
  Startup stops on migration failure so the application never serves an outdated schema.
  """

  @doc """
  Applies pending migrations for every configured repository and returns `:ok`.
  Imports the bundled geography catalog idempotently after migrations.
  Raises if a repository cannot start, a migration fails, or the import fails. Already applied migrations
  are skipped by Ecto, which also locks migrations against concurrent startup attempts.
  """
  @spec migrate() :: :ok
  def migrate do
    Application.load(:casa_em_dia)

    for repo <- Application.fetch_env!(:casa_em_dia, :ecto_repos) do
      {:ok, _, _} =
        Ecto.Migrator.with_repo(repo, fn started_repo ->
          Ecto.Migrator.run(started_repo, :up, all: true)
          CasaEmDia.Geography.Catalog.import!(started_repo)
        end)
    end

    :ok
  end
end
