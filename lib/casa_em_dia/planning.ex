defmodule CasaEmDia.Planning do
  @moduledoc "Owned project forecasts derived from the selected budget. Stage amounts are proportional planning estimates, never quotations or payments; the reserve and acquisition balance remain outside monthly construction costs."
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Budgets
  alias CasaEmDia.Budgets.Estimate
  alias CasaEmDia.Planning.{Schedule, Template}
  alias CasaEmDia.Projects.Project

  @doc "Allocates the construction subtotal using the reference stage weights and derives monthly totals."
  @spec timeline(Scope.t(), Project.t(), Date.t()) :: map()
  def timeline(scope, project, date) do
    budget = Budgets.get_budget(scope, project)
    estimate = Budgets.estimate(scope, project, budget)
    template = Template.stages()
    amounts = allocate(Estimate.money(estimate.subtotal), Enum.map(template, & &1.amount.amount))

    stages =
      Enum.zip_with(template, amounts, fn stage, amount ->
        item_amounts = allocate(amount, Enum.map(stage.items, & &1.amount.amount))

        items =
          Enum.zip_with(stage.items, item_amounts, fn item, item_amount ->
            %{
              item
              | amount: item_amount,
                scope:
                  "Rateio estimado da base da obra; não representa cotação nem valor contratado."
            }
          end)

        %{stage | amount: amount, items: items}
      end)

    date
    |> Schedule.timeline(stages, Estimate.reserve_money(estimate))
    |> Map.merge(%{
      land_balance: estimate.land_balance,
      funding_total: estimate.funding_total,
      page_title: "Cronograma — #{project.name}"
    })
  end

  @doc "Distributes cents proportionally to positive weights, assigning remaining cents in input order. The output always sums to the supplied nonnegative amount."
  @spec allocate(Money.t(), [pos_integer()]) :: [Money.t()]
  def allocate(%Money{amount: cents}, weights) when cents >= 0 do
    total = Enum.sum(weights)
    amounts = Enum.map(weights, &div(cents * &1, total))
    remainder = cents - Enum.sum(amounts)

    amounts
    |> Enum.with_index()
    |> Enum.map(fn {amount, index} ->
      Money.new(amount + if(index < remainder, do: 1, else: 0))
    end)
  end
end
