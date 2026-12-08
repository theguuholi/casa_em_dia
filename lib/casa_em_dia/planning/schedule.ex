defmodule CasaEmDia.Planning.Schedule do
  @moduledoc "Calculates overlapping reference stage dates and monthly cash flow. Integer-cent remainders are allocated to the first months, preserving every stage total."
  @doc "Builds the reference twelve-month calendar from supplied stage amounts and a separate reserve."
  @spec timeline(Date.t(), [map()], Money.t()) :: map()
  def timeline(start_date, input_stages, reserve) do
    count = 12
    offsets = [0, 2, 3, 5, 6, 7, 10]

    stages =
      Enum.zip_with(input_stages, offsets, fn stage, offset ->
        duration = stage.duration
        first = Date.shift(Date.beginning_of_month(start_date), month: offset)
        last = Date.shift(first, month: duration - 1)

        Map.merge(stage, %{
          offset: offset,
          duration: duration,
          period:
            "#{short_month(first.month)} #{first.year} – #{short_month(last.month)} #{last.year}",
          bar_style: "grid-column: #{offset + 1} / #{offset + duration + 1}"
        })
      end)

    stages =
      Enum.map(stages, fn stage ->
        overlaps =
          stages
          |> Enum.filter(fn other ->
            other.id != stage.id and
              max(stage.offset, other.offset) <
                min(stage.offset + stage.duration, other.offset + other.duration)
          end)
          |> Enum.map(fn other ->
            first =
              Date.shift(Date.beginning_of_month(start_date),
                month: max(stage.offset, other.offset)
              )

            last =
              Date.shift(Date.beginning_of_month(start_date),
                month: min(stage.offset + stage.duration, other.offset + other.duration) - 1
              )

            %{
              name: other.name,
              period:
                "#{short_month(first.month)} #{first.year} – #{short_month(last.month)} #{last.year}"
            }
          end)

        Map.put(stage, :overlaps, overlaps)
      end)

    months =
      Enum.map(0..(count - 1), fn offset ->
        date = Date.shift(Date.beginning_of_month(start_date), month: offset)
        amount = stages |> Enum.map(&monthly_amount(&1, offset)) |> Enum.sum()

        %{
          label: short_month(date.month),
          year: date.year,
          full_label: month_label(date),
          amount: Money.new(amount)
        }
      end)

    peak = Enum.max_by(months, & &1.amount.amount)

    %{
      stages: stages,
      months: months,
      start_date: start_date,
      stage_months: stage_months(hd(stages), months),
      duration_months: count,
      calendar_period: "#{hd(months).full_label} – #{List.last(months).full_label}",
      margin_period: month_label(Date.shift(start_date, month: count + ceil(count * 0.15) - 1)),
      peak_period: peak.full_label,
      peak_amount: peak.amount,
      page_title: "Cronograma — prévia",
      total: Money.new(Enum.sum(Enum.map(stages, & &1.amount.amount))),
      reserve: reserve,
      total_with_reserve:
        Money.new(Enum.sum(Enum.map(stages, & &1.amount.amount)) + reserve.amount)
    }
  end

  @doc "Returns one stage's own disbursements in its active months, excluding overlapping stages."
  @spec stage_months(map(), [map()]) :: [map()]
  def stage_months(stage, months) do
    months
    |> Enum.with_index()
    |> Enum.slice(stage.offset, stage.duration)
    |> Enum.map(fn {month, index} ->
      Map.put(month, :amount, Money.new(monthly_amount(stage, index)))
    end)
  end

  defp monthly_amount(stage, month) do
    index = month - stage.offset

    if index >= 0 and index < stage.duration do
      div(stage.amount.amount, stage.duration) +
        if(index < rem(stage.amount.amount, stage.duration), do: 1, else: 0)
    else
      0
    end
  end

  defp month_name(month),
    do:
      Enum.at(
        ~w(Janeiro Fevereiro Março Abril Maio Junho Julho Agosto Setembro Outubro Novembro Dezembro),
        month - 1
      )

  defp short_month(month),
    do: Enum.at(~w(Jan Fev Mar Abr Mai Jun Jul Ago Set Out Nov Dez), month - 1)

  defp month_label(date), do: "#{month_name(date.month)} / #{date.year}"
end
