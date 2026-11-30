defmodule CasaEmDia.Release do
  @moduledoc """
  Runs database migrations from a production release without starting the web server.
  Startup stops on migration failure so the application never serves an outdated schema.
  """

  @doc """
  Applies pending migrations for every configured repository and returns `:ok`.
  Raises if a repository cannot start or a migration fails. Already applied migrations
  are skipped by Ecto, which also locks migrations against concurrent startup attempts.
  """
  @spec migrate() :: :ok
  def migrate do
    Application.load(:casa_em_dia)

    for repo <- Application.fetch_env!(:casa_em_dia, :ecto_repos) do
      {:ok, _, _} = Ecto.Migrator.with_repo(repo, &Ecto.Migrator.run(&1, :up, all: true))
    end

    :ok
  end
end
