defmodule CasaEmDia.Lands.Analysis do
  @moduledoc "Pure decimal estimates for land dossiers. Slope bands are explicitly illustrative assumptions, never legal or engineering assessments. Missing costs remain unknown."
  alias CasaEmDia.Lands.ProjectLand
  alias Decimal, as: D

  @doc "Computes estimates from validated inputs. Explicit containment rates override the illustrative slope reference; no result is persisted."
  @spec calculate(ProjectLand.t()) :: map()
  def calculate(land) do
    rate = land.containment_rate || reference_rate(land.slope_percent)
    containment = multiply_percent(land.construction_base_estimate, rate)
    infrastructure = infrastructure_cost(land)
    total = total([land.asking_price, containment, infrastructure])
    difference = difference(land.market_reference_price, total)
    negative = Enum.count(land.checks, &(&1.answer == :no))
    pending = Enum.count(land.checks, &(&1.answer == :pending))

    %{
      discount: discount(land.asking_price, land.market_reference_price),
      rate: rate,
      rate_source: if(land.containment_rate, do: :informed, else: :reference),
      containment: containment,
      total: total,
      difference: difference,
      infrastructure: infrastructure,
      solar: solar_alert(land.solar_orientation),
      verdict: verdict(land, negative, pending, difference),
      negative: negative,
      pending: pending,
      slope: slope_label(land.slope_percent),
      summary: summary(negative, pending, land.individual_registration)
    }
  end

  defp reference_rate(nil), do: nil

  defp reference_rate(slope) do
    cond do
      D.compare(slope, 5) == :lt -> D.new(0)
      D.compare(slope, 15) == :lt -> D.new(5)
      D.compare(slope, 30) == :lt -> D.new(15)
      true -> nil
    end
  end

  defp slope_label(nil), do: "Não informada"

  defp slope_label(slope) do
    cond do
      D.compare(slope, 5) == :lt -> "Baixo"
      D.compare(slope, 15) == :lt -> "Médio — contenção simples"
      D.compare(slope, 30) == :lt -> "Alto — exige contenção robusta"
      true -> "Fora do limite do modelo — declividade a partir de 30%"
    end
  end

  defp infrastructure_cost(%{water_availability: :available, sewage_availability: :available}),
    do: Money.new(0, :BRL)

  defp infrastructure_cost(land) do
    if land.water_availability == :unavailable or land.sewage_availability == :unavailable,
      do: land.infrastructure_estimate,
      else: nil
  end

  defp solar_alert(:west),
    do: "Risco alto — fachada oeste exige proteção solar (brise/vidro especial)"

  defp solar_alert(:north), do: "Favorável — boa captação solar de inverno"
  defp solar_alert(:unknown), do: "Aguardando informação"
  defp solar_alert(_orientation), do: "Neutro"

  defp verdict(land, negative, pending, difference) do
    cond do
      land.slope_percent && D.compare(land.slope_percent, 30) != :lt ->
        "Terreno inviável — declividade a partir de 30% (regra da planilha)"

      land.individual_registration == :no ->
        "Terreno com risco investigável — sem matrícula individualizada"

      negative > 0 ->
        "Terreno com risco investigável — pendência no checklist jurídico"

      difference && Money.negative?(difference) ->
        "Terreno com risco investigável — custo de implantação supera o valor de mercado"

      incomplete?(land, pending, difference) ->
        "Diagnóstico incompleto — preencha as informações pendentes"

      true ->
        "Terreno seguro — classificação da planilha"
    end
  end

  defp incomplete?(land, pending, difference) do
    pending > 0 or length(land.checks) != 6 or land.individual_registration == :unknown or
      is_nil(land.slope_percent) or land.solar_orientation == :unknown or is_nil(difference)
  end

  defp multiply_percent(_base, %D{coef: 0}), do: Money.new(0, :BRL)
  defp multiply_percent(nil, _), do: nil
  defp multiply_percent(_, nil), do: nil

  defp multiply_percent(base, rate) do
    Decimal.Context.with(%Decimal.Context{Decimal.Context.get() | rounding: :half_up}, fn ->
      Money.multiply(base, D.div(rate, 100))
    end)
  end

  defp discount(nil, _), do: nil
  defp discount(_, nil), do: nil

  defp discount(price, reference) do
    if Money.zero?(reference),
      do: nil,
      else:
        reference
        |> Money.subtract(price)
        |> Money.to_decimal()
        |> D.div(Money.to_decimal(reference))
        |> D.mult(100)
        |> D.round(1, :half_up)
  end

  defp total(values) do
    if Enum.any?(values, &is_nil/1),
      do: nil,
      else: Enum.reduce(values, Money.new(0, :BRL), &Money.add/2)
  end

  defp difference(nil, _), do: nil
  defp difference(_, nil), do: nil
  defp difference(reference, total), do: Money.subtract(reference, total)

  defp summary(negative, _, :no),
    do:
      "Matrícula individualizada não informada como disponível; #{negative} respostas negativas no checklist."

  defp summary(negative, _, _) when negative > 0,
    do: "#{negative} verificações precisam de atenção."

  defp summary(_, pending, registration) when pending > 0 or registration == :unknown,
    do: "Verificações pendentes; complete as informações."

  defp summary(_, _, _),
    do: "Sem alertas nas respostas registradas. Isso não certifica a segurança do terreno."
end
