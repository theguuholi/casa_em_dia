defmodule CasaEmDia.Budgets.Estimate do
  @moduledoc "Exact worksheet real-budget calculations. Monetary components remain Decimal cents until presentation; regional references are the supplied worksheet's static values, not live quotes."
  alias CasaEmDia.Budgets.Budget
  alias CasaEmDia.Projects.Project

  @typedoc "Exact cent amounts and reference factors forming the full estimate. Capital-dependent results are nil when capital is absent."
  @type t :: %{
          area: Decimal.t(),
          cub: Money.t(),
          finish_factor: Decimal.t(),
          base: Decimal.t(),
          fees: Decimal.t(),
          foundation: Decimal.t(),
          legal: Decimal.t(),
          subtotal: Decimal.t(),
          reserve_percent: Decimal.t(),
          reserve: Decimal.t(),
          total: Decimal.t(),
          difference: Decimal.t() | nil,
          sufficient?: boolean() | nil
        }

  @doc "Calculates base, CUB exclusions, reserve, total and capital gap without intermediate rounding."
  @spec calculate(
          Budget.t(),
          Decimal.t(),
          String.t(),
          Project.construction_standard(),
          Money.t() | nil
        ) :: t()
  def calculate(budget, area, state, standard, capital) do
    cub = cub(state, standard)
    finish = finish(standard)
    base = area |> Decimal.mult(cub.amount) |> Decimal.mult(finish)
    fees = Decimal.mult(area, budget.fee_per_m2.amount)
    foundation = percent(base, budget.foundation_percent)
    legal = percent(base, budget.legal_percent)
    subtotal = Enum.reduce([fees, foundation, legal], base, &Decimal.add/2)
    reserve_percent = reserve_percent(budget, standard)
    reserve = percent(subtotal, reserve_percent)
    total = Decimal.add(subtotal, reserve)
    difference = if capital, do: Decimal.sub(capital.amount, total)

    %{
      area: area,
      cub: cub,
      finish_factor: finish,
      base: base,
      fees: fees,
      foundation: foundation,
      legal: legal,
      subtotal: subtotal,
      reserve_percent: reserve_percent,
      reserve: reserve,
      total: total,
      difference: difference,
      sufficient?: if(difference, do: Decimal.compare(difference, 0) != :lt)
    }
  end

  @doc "Rounds an exact cent value once for Money display or downstream currency comparison."
  @spec money(Decimal.t() | nil) :: Money.t() | nil
  def money(nil), do: nil
  def money(cents), do: cents |> Decimal.round(0, :half_up) |> Decimal.to_integer() |> Money.new()

  defp cub("SP", :normal), do: Money.new(260_974)
  defp cub("SC", :normal), do: Money.new(336_602)
  defp cub(_, :normal), do: Money.new(240_000)
  defp cub(_, :low), do: Money.new(170_000)
  defp cub(_, :high), do: Money.new(350_000)
  defp finish(:low), do: Decimal.new(1)
  defp finish(:normal), do: Decimal.new("1.2")
  defp finish(:high), do: Decimal.new("1.75")
  defp reserve_percent(%Budget{work_type: :new_construction}, :low), do: Decimal.new(10)
  defp reserve_percent(%Budget{work_type: :new_construction}, :normal), do: Decimal.new("13.5")
  defp reserve_percent(%Budget{work_type: :new_construction}, :high), do: Decimal.new(15)
  defp reserve_percent(%Budget{property_age: :over_20}, _), do: Decimal.new("22.5")
  defp reserve_percent(_, _), do: Decimal.new("17.5")
  defp percent(base, percentage), do: base |> Decimal.mult(percentage) |> Decimal.div(100)
end
