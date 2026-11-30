defmodule CasaEmDia.Geography do
  @moduledoc "Queries the local IBGE catalog for state and municipality selection without external requests."
  import Ecto.Query

  alias CasaEmDia.Geography.City
  alias CasaEmDia.Geography.State
  alias CasaEmDia.Repo

  @doc "Lists federative units in name order."
  @spec list_states() :: [State.t()]
  def list_states, do: Repo.all(from s in State, order_by: s.name)

  @doc "Lists cities in a selected state, optionally filtering by an unaccented name fragment. Missing state returns an empty list."
  @spec list_cities(integer() | nil) :: [City.t()]
  @spec list_cities(integer() | nil, String.t()) :: [City.t()]
  def list_cities(state_id, search \\ "")
  def list_cities(nil, _search), do: []

  def list_cities(state_id, search) do
    normalized =
      search
      |> String.normalize(:nfd)
      |> String.replace(~r/\p{Mn}/u, "")
      |> String.downcase()
      |> String.trim()

    Repo.all(
      from c in City,
        where:
          c.state_id == ^state_id and fragment("strpos(?, ?) > 0", c.search_name, ^normalized),
        order_by: c.name
    )
  end

  @doc "Checks that the selected municipality belongs to the selected state."
  @spec city_in_state?(integer(), integer()) :: boolean()
  def city_in_state?(city_id, state_id) do
    Repo.exists?(from c in City, where: c.id == ^city_id and c.state_id == ^state_id)
  end
end
