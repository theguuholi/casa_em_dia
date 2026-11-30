defmodule CasaEmDia.LandsFixtures do
  @moduledoc "Owned land records for domain and LiveView scenarios."
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Lands

  def land_attributes(attrs \\ %{}) do
    Enum.into(attrs, %{
      area_m2: "300",
      asking_price: "300000",
      market_reference_price: "320000",
      slope_percent: "2",
      construction_base_estimate: "500000",
      infrastructure_estimate: "0",
      property_type: :condominium,
      solar_orientation: :east,
      water_availability: :available,
      sewage_availability: :available,
      individual_registration: :yes
    })
  end

  def land_fixture(user, project, attrs \\ %{}) do
    {:ok, land} = Lands.create_land(Scope.for_user(user), project.id, land_attributes(attrs))
    land
  end
end
