defmodule CasaEmDia.Geography.StateTest do
  use CasaEmDia.DataCase, async: true
  alias CasaEmDia.Geography.City
  alias CasaEmDia.Geography.State

  test "preserves official IDs and rejects duplicate abbreviations" do
    Repo.insert!(%State{id: 35, name: "São Paulo", abbreviation: "SP"})
    assert Repo.get!(State, 35).abbreviation == "SP"
    assert State.__schema__(:autogenerate_id) == nil
    assert State.__schema__(:association, :cities).related == City

    assert_raise Ecto.ConstraintError, fn ->
      Repo.insert!(%State{id: 99, name: "Duplicate", abbreviation: "SP"}, mode: :savepoint)
    end
  end
end
