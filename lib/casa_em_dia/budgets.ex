defmodule CasaEmDia.Budgets do
  @moduledoc "Owns scoped budget assumptions and combines current project and room sources into real-cost estimates. No calculated totals or copies of source data are persisted."
  import Ecto.Query
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Budgets.{Budget, Estimate}
  alias CasaEmDia.Lands.Acquisition
  alias CasaEmDia.Programs
  alias CasaEmDia.Projects
  alias CasaEmDia.Projects.Project
  alias CasaEmDia.Repo

  @doc "Loads an owned project's saved budget or the worksheet's editable initial assumptions."
  @spec get_budget(Scope.t(), Project.t()) :: Budget.t()
  def get_budget(scope, project) do
    project = Projects.get_project!(scope, project.id)
    Repo.preload(project, :budget).budget || %Budget{project_id: project.id}
  end

  @doc "Calculates using current source area, state, standard and optional capital."
  @spec estimate(Scope.t(), Project.t(), Budget.t()) :: Estimate.t()
  def estimate(scope, project, budget) do
    project = Projects.get_project!(scope, project.id, [:land, :decision])
    program = Programs.get_program(scope, project)

    estimate =
      Estimate.calculate(
        budget,
        Programs.built_area(program),
        project.city.state.abbreviation,
        project.construction_standard,
        project.available_capital
      )

    land_balance =
      Acquisition.balance(project.land, project.decision && project.decision.has_land)

    funding_total = if land_balance, do: Decimal.add(estimate.total, land_balance.amount)

    funding_difference =
      if funding_total && project.available_capital,
        do: Decimal.sub(project.available_capital.amount, funding_total)

    Map.merge(estimate, %{
      land_balance: land_balance,
      funding_total: funding_total,
      funding_difference: funding_difference
    })
  end

  @doc "Builds a changeset after rechecking project ownership and budget identity."
  @spec change_budget(Scope.t(), Budget.t(), map()) :: Ecto.Changeset.t()
  def change_budget(scope, budget, attrs),
    do: scope |> owned_budget(budget) |> Budget.changeset(attrs)

  @doc "Saves valid assumptions with revision and first-save conflict protection."
  @spec save_budget(Scope.t(), Budget.t(), map()) ::
          {:ok, Budget.t()} | {:error, Ecto.Changeset.t()}
  def save_budget(scope, budget, attrs) do
    scope
    |> change_budget(budget, attrs)
    |> Ecto.Changeset.optimistic_lock(:lock_version)
    |> Repo.insert_or_update(
      stale_error_field: :lock_version,
      stale_error_message: "o orçamento foi alterado em outra aba; recarregue antes de continuar"
    )
  end

  defp owned_budget(scope, %Budget{id: nil, project_id: project_id}) do
    project = Projects.get_project!(scope, project_id)
    %Budget{project_id: project.id}
  end

  defp owned_budget(scope, %Budget{id: id, project_id: project_id, lock_version: version}) do
    project = Projects.get_project!(scope, project_id)
    budget = Repo.one!(from b in Budget, where: b.id == ^id and b.project_id == ^project.id)
    %{budget | lock_version: version}
  end
end
