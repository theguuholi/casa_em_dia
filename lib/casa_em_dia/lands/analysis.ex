defmodule CasaEmDia.Lands.Analysis do
  @moduledoc "Calculates land acquisition, infrastructure and containment estimates, market comparison and diagnostic alerts. Containment depends on an external construction cost estimate."
  alias CasaEmDia.Lands.ProjectLand
  alias Decimal, as: D

  @doc "Evaluates the land diagnosis. Missing optional amounts and slope default to zero. A missing construction cost estimate leaves dependent results unavailable when the containment rate is nonzero."
  @spec calculate(ProjectLand.t(), Money.t() | nil) :: map()
  def calculate(land, construction_base \\ nil) do
    price = land.asking_price || Money.new(0)
    reference = land.market_reference_price || Money.new(0)
    slope = land.slope_percent || D.new(0)
    rate = reference_rate(slope)
    containment = containment(construction_base, rate)

    infrastructure =
      if land.network_available == :no,
        do: land.infrastructure_estimate || Money.new(0),
        else: Money.new(0)

    total =
      if containment,
        do: price |> Money.add(containment) |> Money.add(infrastructure)

    difference = if total, do: Money.subtract(reference, total)
    negative = Enum.count(land.checks, &(&1.answer == :no))

    %{
      discount: discount(price, reference),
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
      D.compare(slope, 30) != :lt -> "Muito alta — declividade de 30% ou mais"
      D.compare(slope, 15) != :lt -> "Alto — exige contenção robusta"
      D.compare(slope, 5) != :lt -> "Médio — contenção simples"
      true -> "Baixo"
    end
  end

  defp containment(_base, nil), do: Money.new(0)
  defp containment(_base, %D{coef: 0}), do: Money.new(0)
  defp containment(nil, _rate), do: nil

  defp containment(base, rate), do: Money.multiply(base, D.div(rate, 100))

  defp solar_alert(:west),
    do: "Risco alto — fachada oeste exige proteção solar (brise/vidro especial)"

  defp solar_alert(:north), do: "Favorável — boa captação solar de inverno"
  defp solar_alert(_orientation), do: "Neutro"

  defp verdict(land, slope, negative, difference) do
    cond do
      D.compare(slope, 30) != :lt ->
        "Terreno inviável — declividade elevada"

      land.individual_registration == :no ->
        "Terreno com risco investigável — sem matrícula individualizada"

      negative > 0 ->
        "Terreno com risco investigável — pendência no checklist jurídico"

      is_nil(difference) ->
        "Aguardando custo base da construção"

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
