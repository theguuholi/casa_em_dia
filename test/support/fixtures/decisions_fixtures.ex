defmodule CasaEmDia.DecisionsFixtures do
  @moduledoc "Owned path comparison fixtures and source updates for user journeys."
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Decisions
  alias CasaEmDia.Lands
  alias CasaEmDia.Programs

  def decision_fixture(user, project, attrs \\ %{}) do
    scope = Scope.for_user(user)

    {:ok, decision} =
      Decisions.save_decision(scope, Decisions.get_decision(scope, project), attrs)

    decision
  end

  def update_sources_fixture(user, project) do
    scope = Scope.for_user(user)
    {:ok, _} = Lands.update_land(scope, project.id, %{asking_price: "410000"})

    {:ok, _} =
      Programs.save_program(scope, Programs.get_program(scope, project), %{
        rooms: [%{name: "Sala", area: "100"}]
      })
  end
end
