defmodule CasaEmDia.GeographyFixtures do
  @moduledoc "Small, official-code locality fixtures isolated by the SQL sandbox."
  alias CasaEmDia.Geography.City
  alias CasaEmDia.Geography.State
  alias CasaEmDia.Repo

  def geography_fixture do
    for state <- [
          %State{id: 35, name: "São Paulo", abbreviation: "SP"},
          %State{id: 31, name: "Minas Gerais", abbreviation: "MG"}
        ] do
      Repo.insert!(state, on_conflict: :nothing)
    end

    for city <- [
          %City{id: 3_533_403, name: "Nova Odessa", search_name: "nova odessa", state_id: 35},
          %City{id: 3_550_308, name: "São Paulo", search_name: "sao paulo", state_id: 35},
          %City{
            id: 3_106_200,
            name: "Belo Horizonte",
            search_name: "belo horizonte",
            state_id: 31
          }
        ] do
      Repo.insert!(city, on_conflict: :nothing)
    end

    :ok
  end
end
