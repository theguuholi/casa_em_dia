defmodule CasaEmDia.Lands.Analysis do
  @moduledoc "Calculations from worksheet 3, cells B7 and B23:B33. The construction base is an external dependency from worksheet 5 B10, never a land input."
  alias CasaEmDia.Lands.ProjectLand
  alias Decimal, as: D

  @doc "Evaluates worksheet formulas. Blank local numeric cells act as zero. A missing external construction base blocks dependent results when the rate is nonzero."
  @spec calculate(ProjectLand.t(), Money.t() | nil) :: map()
  def calculate(land, construction_base \\ nil) do
    slope = land.slope_percent || D.new(0)
    rate = reference_rate(slope)
    containment = containment(construction_base, rate)

    infrastructure =
      if land.network_available == :no,
        do: amount(land.infrastructure_estimate),
        else: amount(nil)

    total =
      if containment,
        do: land.asking_price |> amount() |> Money.add(containment) |> Money.add(infrastructure)

    difference = if total, do: Money.subtract(amount(land.market_reference_price), total)
    negative = Enum.count(land.checks, &(&1.answer == :no))

    %{
      discount: discount(amount(land.asking_price), amount(land.market_reference_price)),
      rate: rate,
      containment: containment,
      total: total,
      difference: difference,
      solar: solar_alert(land.solar_orientation),
      verdict: verdict(land, slope, negative, difference),
      negative: negative,
      slope: slope_label(slope)
    }
  end

  defp amount(nil), do: Money.new(0, :BRL)
  defp amount(value), do: value

  defp reference_rate(slope) do
    cond do
      D.compare(slope, 30) != :lt -> nil
      D.compare(slope, 15) != :lt -> D.new(15)
      D.compare(slope, 5) != :lt -> D.new(5)
      true -> D.new(0)
    end
  end

  defp slope_label(slope) do
    cond do
      D.compare(slope, 30) != :lt -> "ILEGAL — acima do limite legal (30%)"
      D.compare(slope, 15) != :lt -> "Alto — exige contenção robusta"
      D.compare(slope, 5) != :lt -> "Médio — contenção simples"
      true -> "Baixo"
    end
  end

  defp containment(_base, nil), do: Money.new(0, :BRL)
  defp containment(_base, %D{coef: 0}), do: Money.new(0, :BRL)
  defp containment(nil, _rate), do: nil

  defp containment(base, rate) do
    Decimal.Context.with(%Decimal.Context{Decimal.Context.get() | rounding: :half_up}, fn ->
      Money.multiply(base, D.div(rate, 100))
    end)
  end

  defp solar_alert(:west),
    do: "Risco alto — fachada oeste exige proteção solar (brise/vidro especial)"

  defp solar_alert(:north), do: "Favorável — boa captação solar de inverno"
  defp solar_alert(_orientation), do: "Neutro"

  defp verdict(land, slope, negative, difference) do
    cond do
      D.compare(slope, 30) != :lt ->
        "Terreno inviável — declividade ilegal"

      land.individual_registration == :no ->
        "Terreno com risco investigável — sem matrícula individualizada"

      negative > 0 ->
        "Terreno com risco investigável — pendência no checklist jurídico"

      is_nil(difference) ->
        "Aguardando custo base da obra (aba 5)"

      Money.negative?(difference) ->
        "Terreno com risco investigável — custo real supera o valor de mercado"

      true ->
        "Terreno seguro"
    end
  end

  defp discount(price, reference) do
    if Money.zero?(reference) do
      nil
    else
      reference
      |> Money.subtract(price)
      |> Money.to_decimal()
      |> D.div(Money.to_decimal(reference))
      |> D.mult(100)
      |> D.round(1, :half_up)
    end
  end
end
