defmodule CasaEmDiaWeb.PlanningPreviewLive.Samples do
  @moduledoc "Fixed demonstration content for reviewing the planning UI. Calendar labels can follow a selected start date; no project data or persistence are used."
  @doc "Returns the reference stages used by the demonstration."
  @spec stages() :: [map()]
  def stages, do: CasaEmDia.Planning.Template.stages()

  @doc "Returns static page assigns for the timeline."
  @spec timeline() :: map()
  def timeline, do: timeline(~D[2027-01-01])

  @doc "Builds a twelve-month preview with four months of design work overlapping released construction fronts."
  @spec timeline(Date.t()) :: map()
  def timeline(start_date),
    do: CasaEmDia.Planning.Schedule.timeline(start_date, stages(), Money.new(7_760_326))

  @doc "Parses the optional preview date; a missing value uses today, while invalid dates return an error."
  @spec parse_start(String.t() | nil) :: {:ok, Date.t()} | {:error, atom()}
  def parse_start(nil), do: {:ok, Date.utc_today()}
  def parse_start(value), do: Date.from_iso8601(value)

  @doc "Returns example task checklists and derives stage completion exclusively from checked tasks. Unknown URL values are ignored."
  @spec checklist(term()) :: map()
  def checklist(value) do
    definitions = [
      [
        "Levantamentos e programa definidos",
        "Projeto arquitetônico executivo detalhado",
        "Projetos complementares compatibilizados",
        "Aprovações necessárias obtidas"
      ],
      ["Locação conferida", "Fundação executada", "Infraestrutura conferida"],
      ["Estrutura conferida", "Alvenaria concluída", "Cobertura concluída"],
      [
        "Instalações elétricas conferidas",
        "Instalações hidráulicas conferidas",
        "Testes realizados"
      ],
      ["Impermeabilização testada", "Reboco concluído", "Contrapiso conferido"],
      ["Esquadrias instaladas", "Revestimentos concluídos", "Pintura finalizada"],
      ["Vistoria realizada", "Pendências resolvidas", "Regularização conferida"]
    ]

    selected = if is_binary(value), do: String.split(value, ","), else: []

    progress =
      definitions
      |> Enum.with_index(1)
      |> Map.new(fn {labels, stage_id} ->
        items =
          labels
          |> Enum.with_index(1)
          |> Enum.map(fn {label, index} -> %{id: "#{stage_id}-#{index}", label: label} end)

        count = Enum.count(items, &(&1.id in selected))

        status =
          cond do
            count == length(items) -> "Concluída"
            count == 0 -> "Pendente"
            true -> "Em andamento"
          end

        {stage_id, %{items: items, count: count, status: status}}
      end)

    checked =
      for {_id, stage} <- Enum.sort(progress),
          item <- stage.items,
          item.id in selected,
          do: item.id

    completed =
      for {id, stage} <- Enum.sort(progress), stage.status == "Concluída", do: to_string(id)

    %{checked_ids: checked, completed_ids: completed, stage_progress: progress}
  end

  @doc "Groups demonstration payments under their stage item and derives each item's spent and remaining amounts."
  @spec cost_items(map(), map()) :: [map()]
  def cost_items(stage, scenario) do
    stage.items
    |> Enum.with_index(1)
    |> Enum.map(fn {item, position} ->
      expenses = Enum.filter(scenario.expenses, &(&1.item_position == position))
      actual = Money.new(Enum.sum(Enum.map(expenses, & &1.amount.amount)))

      Map.merge(item, %{
        id: "#{stage.id}-#{position}",
        expenses: expenses,
        actual: actual,
        balance: Money.subtract(item.amount, actual)
      })
    end)
  end

  @doc "Returns one of the three visual expense scenarios; unknown values show the filled example."
  @spec scenario(String.t() | nil) :: map()
  def scenario("empty"),
    do: %{
      key: "empty",
      actual: Money.new(0),
      balance: Money.new(3_449_034),
      balance_label: "Saldo previsto",
      expenses: []
    }

  def scenario("over-budget"),
    do: %{
      key: "over-budget",
      actual: Money.new(3_600_000),
      balance: Money.new(150_966),
      balance_label: "Acima do previsto",
      expenses: [
        %{
          item_position: 1,
          description: "Projeto arquitetônico executivo e revisões",
          amount: Money.new(3_600_000),
          date: "2027-02-03",
          reason: "Revisões adicionais contratadas após alteração do escopo."
        }
      ]
    }

  def scenario(_),
    do: %{
      key: "filled",
      actual: Money.new(1_200_000),
      balance: Money.new(2_249_034),
      balance_label: "Saldo previsto",
      expenses: [
        %{
          item_position: 1,
          description: "Entrada do projeto arquitetônico executivo",
          amount: Money.new(1_200_000),
          date: "2027-01-12",
          reason: "Parcela inicial prevista no contrato de projeto executivo."
        }
      ]
    }
end
