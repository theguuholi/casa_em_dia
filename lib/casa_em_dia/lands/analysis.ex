defmodule CasaEmDia.Lands.Analysis do
  @moduledoc "Pure decimal estimates for land dossiers. Slope bands are explicitly illustrative assumptions, never legal or engineering assessments. Missing costs remain unknown."
  alias CasaEmDia.Lands.ProjectLand
  alias Decimal, as: D

  @doc "Computes estimates from validated inputs. Explicit containment rates override the illustrative slope reference; no result is persisted."
  @spec calculate(ProjectLand.t()) :: map()
  def calculate(land) do
    rate = land.containment_rate || reference_rate(land.slope_percent)
    containment = multiply_percent(land.construction_base_estimate, rate)
    total = total([land.asking_price, containment, land.infrastructure_estimate])
    negative = Enum.count(land.checks, &(&1.answer == :no))
    pending = Enum.count(land.checks, &(&1.answer == :pending))

    %{
      discount: discount(land.asking_price, land.market_reference_price),
      rate: rate,
      rate_source: if(land.containment_rate, do: :informed, else: :reference),
      containment: containment,
      total: total,
      difference: difference(land.market_reference_price, total),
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
      D.compare(slope, 5) == :lt -> "Faixa abaixo de 5%"
      D.compare(slope, 15) == :lt -> "Faixa de 5% a menos de 15%"
      D.compare(slope, 30) == :lt -> "Faixa de 15% a menos de 30%"
      true -> "A partir de 30% — sem estimativa automática"
    end
  end

  defp multiply_percent(nil, _), do: nil
  defp multiply_percent(_, nil), do: nil

  defp multiply_percent(base, rate),
    do: base |> D.mult(rate) |> D.div(100) |> D.round(2, :half_up)

  defp discount(nil, _), do: nil
  defp discount(_, nil), do: nil

  defp discount(price, reference) do
    if D.equal?(reference, 0),
      do: nil,
      else: reference |> D.sub(price) |> D.div(reference) |> D.mult(100) |> D.round(1, :half_up)
  end

  defp total(values) do
    if Enum.any?(values, &is_nil/1),
      do: nil,
      else: values |> Enum.reduce(D.new(0), &D.add/2) |> D.round(2, :half_up)
  end

  defp difference(nil, _), do: nil
  defp difference(_, nil), do: nil
  defp difference(reference, total), do: reference |> D.sub(total) |> D.round(2, :half_up)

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
