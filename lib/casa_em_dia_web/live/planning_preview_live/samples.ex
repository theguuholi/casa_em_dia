defmodule CasaEmDiaWeb.PlanningPreviewLive.Samples do
  @moduledoc "Fixed demonstration content for reviewing the planning UI. No project data, financial calculations or persistence are used."
  @doc "Returns the seven static stages used by the preview."
  @spec stages() :: [map()]
  def stages,
    do: [
      %{
        id: 1,
        name: "Projetos e aprovações",
        period: "Jan–Fev 2027",
        amount: Money.new(3_449_034),
        duration: 2,
        bar_style: "grid-column: 1 / 3",
        icon: "hero-document-text",
        items: [
          %{
            name: "Projeto arquitetônico executivo",
            amount: Money.new(1_304_800),
            scope: "163,1 m² × R$ 80,00/m². Detalhamento arquitetônico incluído."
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
            name: "Materiais e serviços",
            amount: Money.new(5_748_389),
            scope: "Composição de demonstração; ainda sem cotações vinculadas."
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
            name: "Materiais e serviços",
            amount: Money.new(15_520_651),
            scope: "Composição de demonstração; ainda sem cotações vinculadas."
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
            name: "Materiais e serviços",
            amount: Money.new(8_047_745),
            scope: "Composição de demonstração; ainda sem cotações vinculadas."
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
            name: "Materiais e serviços",
            amount: Money.new(6_323_228),
            scope: "Composição de demonstração; ainda sem cotações vinculadas."
          }
        ]
      },
      %{
        id: 6,
        name: "Acabamentos, esquadrias e pintura",
        period: "Set–Nov 2027",
        amount: Money.new(16_095_490),
        duration: 3,
        bar_style: "grid-column: 9 / 12",
        icon: "hero-paint-brush",
        items: [
          %{
            name: "Materiais e serviços",
            amount: Money.new(16_095_490),
            scope: "Composição de demonstração; ainda sem cotações vinculadas."
          }
        ]
      },
      %{
        id: 7,
        name: "Vistoria e regularização",
        period: "Dez–Dez 2027",
        amount: Money.new(2_299_356),
        duration: 1,
        bar_style: "grid-column: 12 / 13",
        icon: "hero-clipboard-document-check",
        items: [
          %{
            name: "Materiais e serviços",
            amount: Money.new(2_299_356),
            scope: "Composição de demonstração; ainda sem cotações vinculadas."
          }
        ]
      }
    ]

  @doc "Returns static monthly labels and illustrative disbursements."
  @spec months() :: [map()]
  def months,
    do: [
      %{label: "Jan", amount: Money.new(1_724_517)},
      %{label: "Fev", amount: Money.new(1_724_517)},
      %{label: "Mar", amount: Money.new(5_748_389)},
      %{label: "Abr", amount: Money.new(5_173_551)},
      %{label: "Mai", amount: Money.new(5_173_550)},
      %{label: "Jun", amount: Money.new(9_197_423)},
      %{label: "Jul", amount: Money.new(7_185_486)},
      %{label: "Ago", amount: Money.new(3_161_614)},
      %{label: "Set", amount: Money.new(5_365_164)},
      %{label: "Out", amount: Money.new(5_365_163)},
      %{label: "Nov", amount: Money.new(5_365_163)},
      %{label: "Dez", amount: Money.new(2_299_356)}
    ]

  @doc "Returns static page assigns for the timeline."
  @spec timeline() :: map()
  def timeline,
    do: %{
      stages: stages(),
      months: months(),
      page_title: "Cronograma — prévia",
      total: Money.new(57_483_893),
      reserve: Money.new(7_760_326),
      total_with_reserve: Money.new(65_244_219)
    }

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
          description: "Projetos executivos e complementares",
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
          description: "Entrada do projeto arquitetônico executivo",
          amount: Money.new(1_200_000),
          date: "2027-01-12",
          reason: "Parcela inicial prevista no contrato de projeto executivo."
        }
      ]
    }
end
