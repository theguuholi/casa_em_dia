defmodule CasaEmDia.DesignCosts do
  @moduledoc "Owns payments in Projects and Approvals. Every read/write checks project ownership. Item identities are fixed, and current budget references remain separate from paid amounts."
  import Ecto.Query
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Budgets
  alias CasaEmDia.Budgets.Estimate
  alias CasaEmDia.DesignCosts.Expense
  alias CasaEmDia.Projects
  alias CasaEmDia.Repo

  @items [
    {"architecture", "Projeto arquitetônico executivo"},
    {"structural", "Projeto estrutural"},
    {"electrical", "Projeto elétrico"},
    {"plumbing", "Projeto hidrossanitário"},
    {"coordination", "Compatibilização"},
    {"approvals", "Levantamentos, aprovações e taxas"}
  ]

  @checklist [
    {"survey", "Levantamentos e programa definidos"},
    {"architecture", "Projeto arquitetônico executivo detalhado"},
    {"complementary", "Projetos complementares compatibilizados"},
    {"approvals", "Aprovações necessárias obtidas"}
  ]

  @initial_estimates %{
    "structural" => 650_000,
    "electrical" => 320_000,
    "plumbing" => 280_000,
    "coordination" => 250_000,
    "approvals" => 644_234
  }

  @doc "Saves completion of the fixed design checklist in an owned project, independently of payments. Unknown submitted keys are ignored."
  @spec save_checklist(Scope.t(), Ecto.UUID.t(), map()) :: Projects.Project.t()
  def save_checklist(scope, project_id, values) do
    project = Projects.get_project!(scope, project_id)
    checked = for {key, _label} <- @checklist, values[key] == "true", do: key

    project
    |> Ecto.Changeset.change(design_checked_items: checked)
    |> Repo.update!()
  end

  @doc "Prepares a new payment form, binding its item independently of submitted fields."
  @spec change_expense(String.t(), map()) :: Ecto.Changeset.t()
  def change_expense(item, attrs), do: Expense.changeset(%Expense{}, Map.put(attrs, "item", item))

  @doc "Creates a payment only in an owned project and the specified catalog item."
  @spec create_expense(Scope.t(), Ecto.UUID.t(), String.t(), map()) ::
          {:ok, Expense.t()} | {:error, Ecto.Changeset.t()}
  def create_expense(scope, project_id, item, attrs) do
    project = Projects.get_project!(scope, project_id)

    %Expense{project_id: project.id}
    |> Expense.changeset(Map.put(attrs, "item", item))
    |> Repo.insert()
  end

  @doc "Loads a payment only within an owned project. Missing or foreign identifiers raise not found."
  @spec get_expense!(Scope.t(), Ecto.UUID.t(), Ecto.UUID.t()) :: Expense.t()
  def get_expense!(scope, project_id, id) do
    Projects.get_project!(scope, project_id)
    Repo.one!(from e in Expense, where: e.project_id == ^project_id and e.id == ^id)
  end

  @doc "Builds an owned payment edit without allowing item or project reassignment."
  @spec change_payment(Scope.t(), Expense.t(), map()) :: Ecto.Changeset.t()
  def change_payment(scope, expense, attrs) do
    stored = get_expense!(scope, expense.project_id, expense.id)

    %{stored | lock_version: expense.lock_version}
    |> Expense.changeset(Map.take(attrs, ["amount", "paid_on", "description"]))
  end

  @doc "Saves editable payment fields, rejecting stale forms and preserving ownership and item."
  @spec update_expense(Scope.t(), Expense.t(), map()) ::
          {:ok, Expense.t()} | {:error, Ecto.Changeset.t()}
  def update_expense(scope, expense, attrs) do
    scope
    |> change_payment(expense, attrs)
    |> Ecto.Changeset.optimistic_lock(:lock_version)
    |> Repo.update(
      stale_error_field: :lock_version,
      stale_error_message:
        "este gasto foi alterado em outra aba; cancele e abra a edição novamente"
    )
  end

  @doc "Lists only payments from the owned project, newest payment first."
  @spec list_expenses(Scope.t(), Ecto.UUID.t()) :: [Expense.t()]
  def list_expenses(scope, project_id) do
    Projects.get_project!(scope, project_id)

    Repo.all(
      from e in Expense,
        where: e.project_id == ^project_id,
        order_by: [desc: e.paid_on, desc: e.inserted_at, desc: e.id]
    )
  end

  @doc "Builds the six item summaries and current real-budget reference. The architectural item uses that reference; complementary items retain initial planning estimates, separate from payments."
  @spec summary(Scope.t(), Ecto.UUID.t()) :: map()
  def summary(scope, project_id) do
    project = Projects.get_project!(scope, project_id)
    budget = Budgets.get_budget(scope, project)
    estimate = Budgets.estimate(scope, project, budget)
    reference = Estimate.money(estimate.fees)
    expenses = list_expenses(scope, project_id)

    items =
      Enum.map(@items, fn {key, name} ->
        payments = Enum.filter(expenses, &(Atom.to_string(&1.item) == key))
        actual = total(payments)

        planned =
          if key == "architecture",
            do: reference,
            else: Money.new(Map.fetch!(@initial_estimates, key))

        %{
          key: key,
          name: name,
          expenses: payments,
          actual: actual,
          planned: planned,
          excess:
            if(planned && actual.amount > planned.amount, do: Money.subtract(actual, planned))
        }
      end)

    %{
      project: project,
      checklist: Enum.map(@checklist, fn {key, label} -> %{key: key, label: label} end),
      completed_count: length(project.design_checked_items),
      completed?: length(project.design_checked_items) == length(@checklist),
      items: items,
      actual: total(expenses),
      count: length(expenses),
      reference: reference,
      planned_total: Money.new(Enum.sum(Enum.map(items, & &1.planned.amount))),
      area: estimate.area,
      fee_per_m2: budget.fee_per_m2
    }
  end

  defp total(expenses), do: Money.new(Enum.sum(Enum.map(expenses, & &1.amount.amount)))
end
