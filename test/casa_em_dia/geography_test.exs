defmodule CasaEmDia.GeographyTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.GeographyFixtures

  alias CasaEmDia.Geography

  test "lists states and filters municipalities by state and accent-insensitive text" do
    geography_fixture()
    assert Enum.map(Geography.list_states(), & &1.id) == [31, 35]
    assert Enum.map(Geography.list_cities(35), & &1.id) == [3_533_403, 3_550_308]
    assert [%{id: 3_550_308}] = Geography.list_cities(35, " SÃO ")
    assert [%{id: 3_550_308}] = Geography.list_cities(35, "sao")
    assert [] = Geography.list_cities(35, "%")
    assert [] = Geography.list_cities(99)
    assert [] = Geography.list_cities(nil)
    assert Geography.city_in_state?(3_533_403, 35)
    refute Geography.city_in_state?(3_533_403, 31)
  end
end
