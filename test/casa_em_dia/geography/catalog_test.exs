defmodule CasaEmDia.Geography.CatalogTest do
  use CasaEmDia.DataCase, async: false
  alias CasaEmDia.Geography.Catalog
  alias CasaEmDia.Geography.City
  alias CasaEmDia.Geography.State

  test "imports the complete snapshot and updates existing names idempotently" do
    assert :ok = Catalog.import!()
    assert Repo.aggregate(State, :count) == 27
    assert Repo.aggregate(City, :count) == 5571
    city = Repo.get!(City, 3_533_403)
    assert city.name == "Nova Odessa"
    assert city.state_id == 35
    assert Repo.get!(City, 5_101_837).state_id == 51
    Repo.update_all(City, set: [name: "Outdated"])
    assert :ok = Catalog.import!(Repo)
    assert Repo.get!(City, 3_533_403).name == "Nova Odessa"
    assert Repo.aggregate(City, :count) == 5571

    refute Repo.exists?(
             from c in City, left_join: s in State, on: c.state_id == s.id, where: is_nil(s.id)
           )
  end
end
