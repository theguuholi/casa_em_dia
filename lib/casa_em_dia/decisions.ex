defmodule CasaEmDia.Decisions do
  @moduledoc "Owns housing path inputs, scoped autosave and live references to land and room planning. Only the decision's editable inputs are persisted here."
  import Ecto.Query
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Budgets
  alias CasaEmDia.Budgets.Estimate
  alias CasaEmDia.Decisions.Decision
  alias CasaEmDia.Lands
  alias CasaEmDia.Programs
  alias CasaEmDia.Projects
  alias CasaEmDia.Projects.Project
  alias CasaEmDia.Repo

  @typedoc "Current values from the project's land and room records."
  @type references :: %{
          area: Decimal.t(),
          land_price: Money.t() | nil,
          land_balance: Money.t() | nil,
          acquisition_status: atom(),
          construction_budget: Money.t()
        }

  @doc "Loads the owned project's decision or an empty progressive draft."
  @spec get_decision(Scope.t(), Project.t()) :: Decision.t()
  def get_decision(%Scope{user: %{id: owner_id}}, %Project{owner_id: owner_id} = project) do
    Repo.preload(project, :decision, force: true).decision || %Decision{project_id: project.id}
  end

  def get_decision(_scope, %Project{}), do: raise(Ecto.NoResultsError, queryable: Project)

  @doc "Reads current area and asking price from the source records, never from submitted decision parameters."
  @spec references(Scope.t(), Project.t()) :: references()
  def references(scope, project) do
    land = Lands.get_land(scope, project.id)
    program = Programs.get_program(scope, project)
    budget = Budgets.get_budget(scope, project)
    estimate = Budgets.estimate(scope, project, budget)

    %{
      area: Programs.built_area(program),
      land_price: land && land.asking_price,
      land_balance: estimate.land_balance,
      acquisition_status: if(land, do: land.acquisition_status, else: :unknown),
      construction_budget: Estimate.money(estimate.total)
    }
  end

  @doc "Validates an owned decision; missing fields are allowed for progressive autosave."
  @spec change_decision(Scope.t(), Decision.t(), map()) :: Ecto.Changeset.t()
  def change_decision(scope, decision, attrs) do
    scope |> owned_decision(decision) |> Decision.changeset(attrs)
  end

  @doc "Saves a decision with ownership and revision checks. Invalid or stale edits return a changeset."
  @spec save_decision(Scope.t(), Decision.t(), map()) ::
          {:ok, Decision.t()} | {:error, Ecto.Changeset.t()}
  def save_decision(scope, decision, attrs) do
    scope
    |> change_decision(decision, attrs)
    |> Ecto.Changeset.optimistic_lock(:lock_version)
    |> Repo.insert_or_update(
      stale_error_field: :lock_version,
      stale_error_message: "a comparação foi alterada em outra aba; recarregue antes de continuar"
    )
  end

  defp owned_decision(scope, %Decision{id: nil, project_id: project_id}) do
    project = Projects.get_project!(scope, project_id)
    %Decision{project_id: project.id}
  end

  defp owned_decision(scope, %Decision{id: id, project_id: project_id, lock_version: version}) do
    project = Projects.get_project!(scope, project_id)
    decision = Repo.one!(from d in Decision, where: d.id == ^id and d.project_id == ^project.id)
    %{decision | lock_version: version}
  end
end
