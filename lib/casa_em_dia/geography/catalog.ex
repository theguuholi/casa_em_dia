defmodule CasaEmDia.Geography.Catalog do
  @moduledoc "Imports the versioned IBGE snapshot atomically. Repeated imports update reference data without deleting existing municipalities."
  alias CasaEmDia.Geography.City
  alias CasaEmDia.Geography.State
  alias CasaEmDia.Repo

  @doc "Upserts the packaged catalog into the repository, respecting its migration prefix. Raises on malformed data or persistence failure. No network access is performed."
  @spec import!() :: :ok
  @spec import!(module()) :: :ok
  def import!(repo \\ Repo) do
    %{"states" => states, "cities" => cities} =
      :casa_em_dia
      |> Application.app_dir("priv/geography/ibge.json")
      |> File.read!()
      |> Jason.decode!()

    states =
      Enum.map(states, fn row ->
        %{id: row["id"], name: row["name"], abbreviation: row["abbreviation"]}
      end)

    cities =
      Enum.map(cities, fn row ->
        %{
          id: row["id"],
          name: row["name"],
          search_name: row["search_name"],
          state_id: row["state_id"]
        }
      end)

    prefix = repo.config()[:migration_default_prefix]

    {:ok, :ok} =
      repo.transaction(fn ->
        repo.insert_all(State, states,
          prefix: prefix,
          conflict_target: [:id],
          on_conflict: {:replace, [:name, :abbreviation]}
        )

        cities
        |> Enum.chunk_every(500)
        |> Enum.each(fn batch ->
          repo.insert_all(City, batch,
            prefix: prefix,
            conflict_target: [:id],
            on_conflict: {:replace, [:name, :search_name, :state_id]}
          )
        end)

        :ok
      end)

    :ok
  end
end
