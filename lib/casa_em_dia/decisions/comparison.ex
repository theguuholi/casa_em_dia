defmodule CasaEmDia.Decisions.Comparison do
  @moduledoc "Worksheet path calculations using decimal arithmetic. Waiting measures rent only; construction reads the real budget and adds land only when it is not owned; schedule remains independent."
  alias CasaEmDia.Decisions.Decision
  alias CasaEmDia.Projects.Project

  @typedoc "Calculated amounts; absent inputs remain unavailable instead of becoming zero."
  @type t :: %{
          renovation: Money.t() | nil,
          purchase: Money.t() | nil,
          waiting: Money.t() | nil,
          construction: Money.t() | nil,
          recommendation: :construction | :renovation | :purchase | nil
        }

  @doc "Applies the worksheet's 30% renovation contingency, 4% purchase closing cost and rent horizon."
  @spec calculate(
          Decision.t(),
          %{
            optional(:land_balance) => Money.t() | nil,
            optional(:acquisition_status) => atom(),
            required(:area) => Decimal.t(),
            optional(:land_price) => Money.t() | nil,
            optional(:construction_budget) => Money.t()
          },
          Project.t()
        ) :: t()
  def calculate(decision, references, project) do
    build =
      if Map.get(references, :acquisition_status, :unknown) != :unknown do
        with %Money{} = budget <- Map.get(references, :construction_budget),
             %Money{} = balance <- references.land_balance,
             do: Money.add(budget, balance)
      else
        construction(
          Map.get(references, :construction_budget),
          decision.has_land,
          Map.get(references, :land_price)
        )
      end

    renovation = renovation(decision.has_property, references.area, project.construction_standard)
    purchase = multiply(decision.ready_price, "1.04")

    %{
      renovation: renovation,
      purchase: purchase,
      waiting: multiply(decision.monthly_rent, project.target_months),
      construction: build,
      recommendation: recommendation(build, renovation, purchase, decision.has_property)
    }
  end

  defp construction(nil, _, _), do: nil
  defp construction(_, nil, _), do: nil
  defp construction(budget, true, _), do: budget
  defp construction(budget, false, land), do: Money.add(budget, land || Money.new(0))

  defp recommendation(build, renovation, purchase, has_property) do
    if is_nil(build) or is_nil(purchase) or is_nil(has_property) do
      nil
    else
      [construction: build, renovation: renovation, purchase: purchase]
      |> Enum.reject(fn {_path, amount} -> is_nil(amount) end)
      |> Enum.min_by(fn {_path, amount} -> amount.amount end)
      |> elem(0)
    end
  end

  @doc "Returns the worksheet's renovation unit rate in reais for the project standard."
  @spec renovation_rate(Project.construction_standard()) :: pos_integer()
  def renovation_rate(:low), do: 1750
  def renovation_rate(:normal), do: 3100
  def renovation_rate(:high), do: 7750

  defp renovation(true, area, standard) do
    area |> Decimal.mult(renovation_rate(standard) * 100) |> Decimal.mult("1.30") |> to_money()
  end

  defp renovation(_, _area, _standard), do: nil

  defp multiply(nil, _factor), do: nil

  defp multiply(%Money{amount: amount}, factor),
    do: amount |> Decimal.new() |> Decimal.mult(factor) |> to_money()

  defp to_money(amount),
    do: amount |> Decimal.round(0, :half_up) |> Decimal.to_integer() |> Money.new()
end
