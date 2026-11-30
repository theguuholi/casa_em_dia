defmodule CasaEmDia.Geography.CityTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.GeographyFixtures
  alias CasaEmDia.Geography.City
  alias CasaEmDia.Geography.State

  test "belongs to an existing state with an official integer identifier" do
    geography_fixture()
    assert City.__schema__(:autogenerate_id) == nil
    assert City.__schema__(:association, :state).related == State

    city = Repo.preload(Repo.get!(City, 3_533_403), :state)
    assert city.state.abbreviation == "SP"

    assert_raise Ecto.ConstraintError, fn ->
      Repo.insert!(%City{id: 9_999_999, name: "Invalid", search_name: "invalid", state_id: 99},
        mode: :savepoint
      )
    end

    assert_raise Postgrex.Error, fn ->
      Repo.query!("DELETE FROM states WHERE id = 35", [], mode: :savepoint)
    end
  end
end
