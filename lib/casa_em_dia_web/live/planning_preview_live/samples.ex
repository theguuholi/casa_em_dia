defmodule CasaEmDiaWeb.PlanningPreviewLive.Samples do
  @moduledoc "Fixed demonstration content for reviewing the planning UI. Calendar labels can follow a selected start date; no project data or persistence are used."
  @doc "Returns the seven static stages used by the preview."
  @spec stages() :: [map()]
  def stages,
    do: [
      %{
        id: 1,
        name: "Projetos e aprovações",
        period: "Jan–Abr 2027",
        amount: Money.new(3_449_034),
        duration: 4,
        bar_style: "grid-column: 1 / 5",
        icon: "hero-document-text",
        items: [
          %{
            name: "Projeto arquitetônico executivo",
            amount: Money.new(1_304_800),
            scope:
              "Referência prevista: Orçamento real → honorários de projeto × área construída. Confirmar se os complementares estão incluídos; valor ilustrativo nesta prévia."
          },
          %{
            name: "Projeto estrutural",
            amount: Money.new(650_000),
            scope: "Valor fechado. Dimensionamento e desenhos estruturais."
          },
          %{
            name: "Projeto elétrico",
            amount: Money.new(320_000),
            scope: "Valor fechado. Escopo a conferir na proposta."
          },
          %{
            name: "Projeto hidrossanitário",
            amount: Money.new(280_000),
            scope: "Valor fechado. Escopo a conferir na proposta."
          },
          %{
            name: "Compatibilização",
            amount: Money.new(250_000),
            scope: "Conferência entre disciplinas."
          },
          %{
            name: "Levantamentos, aprovações e taxas",
            amount: Money.new(644_234),
            scope: "Estimativa para os demais serviços e taxas."
          }
        ]
      },
      %{
        id: 2,
        name: "Fundação e infraestrutura",
        period: "Mar–Mar 2027",
        amount: Money.new(5_748_389),
        duration: 1,
        bar_style: "grid-column: 3 / 4",
        icon: "hero-square-3-stack-3d",
        items: [
          %{
            name: "Escavação e preparação",
            amount: Money.new(1_149_678),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          },
          %{
            name: "Armação, formas e concretagem",
            amount: Money.new(3_449_033),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          },
          %{
            name: "Infraestrutura enterrada",
            amount: Money.new(1_149_678),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          }
        ]
      },
      %{
        id: 3,
        name: "Estrutura, alvenaria e cobertura",
        period: "Abr–Jun 2027",
        amount: Money.new(15_520_651),
        duration: 3,
        bar_style: "grid-column: 4 / 7",
        icon: "hero-home-modern",
        items: [
          %{
            name: "Estrutura",
            amount: Money.new(7_760_326),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          },
          %{
            name: "Alvenaria",
            amount: Money.new(3_104_130),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          },
          %{
            name: "Cobertura",
            amount: Money.new(4_656_195),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          }
        ]
      },
      %{
        id: 4,
        name: "Instalações",
        period: "Jun–Jul 2027",
        amount: Money.new(8_047_745),
        duration: 2,
        bar_style: "grid-column: 6 / 8",
        icon: "hero-bolt",
        items: [
          %{
            name: "Instalações elétricas",
            amount: Money.new(4_023_873),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          },
          %{
            name: "Instalações hidráulicas",
            amount: Money.new(4_023_872),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          }
        ]
      },
      %{
        id: 5,
        name: "Reboco, contrapiso e impermeabilização",
        period: "Jul–Ago 2027",
        amount: Money.new(6_323_228),
        duration: 2,
        bar_style: "grid-column: 7 / 9",
        icon: "hero-wrench-screwdriver",
        items: [
          %{
            name: "Reboco",
            amount: Money.new(2_529_291),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          },
          %{
            name: "Contrapiso",
            amount: Money.new(1_896_969),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          },
          %{
            name: "Impermeabilização",
            amount: Money.new(1_896_968),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          }
        ]
      },
      %{
        id: 6,
        name: "Acabamentos, esquadrias e pintura",
        period: "Ago–Nov 2027",
        amount: Money.new(16_095_490),
        duration: 4,
        bar_style: "grid-column: 8 / 12",
        icon: "hero-paint-brush",
        items: [
          %{
            name: "Revestimentos e acabamentos",
            amount: Money.new(8_047_745),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          },
          %{
            name: "Esquadrias",
            amount: Money.new(4_828_647),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          },
          %{
            name: "Pintura",
            amount: Money.new(3_219_098),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          }
        ]
      },
      %{
        id: 7,
        name: "Vistoria e regularização",
        period: "Nov–Dez 2027",
        amount: Money.new(2_299_356),
        duration: 2,
        bar_style: "grid-column: 11 / 13",
        icon: "hero-clipboard-document-check",
        items: [
          %{
            name: "Vistorias e correções finais",
            amount: Money.new(1_149_678),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          },
          %{
            name: "Documentação e regularização",
            amount: Money.new(1_149_678),
            scope: "Distribuição ilustrativa da previsão da etapa; não representa cotação."
          }
        ]
      }
    ]

  @doc "Returns static page assigns for the timeline."
  @spec timeline() :: map()
  def timeline, do: timeline(~D[2027-01-01])

  @doc "Builds a twelve-month preview with four months of design work overlapping released construction fronts."
  @spec timeline(Date.t()) :: map()
  def timeline(start_date) do
    count = 12
    offsets = [0, 2, 3, 5, 6, 7, 10]

    stages =
      Enum.zip_with(stages(), offsets, fn stage, offset ->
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
      stage_months:
        months
        |> Enum.take(hd(stages).duration)
        |> Enum.with_index(fn month, offset ->
          Map.put(month, :amount, Money.new(monthly_amount(hd(stages), offset)))
        end),
      duration_months: count,
      calendar_period: "#{hd(months).full_label} – #{List.last(months).full_label}",
      margin_period: month_label(Date.shift(start_date, month: count + ceil(count * 0.15) - 1)),
      peak_period: peak.full_label,
      peak_amount: peak.amount,
      page_title: "Cronograma — prévia",
      total: Money.new(57_483_893),
      reserve: Money.new(7_760_326),
      total_with_reserve: Money.new(65_244_219)
    }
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
