defmodule CasaEmDia.Planning.Template do
  @moduledoc "Reference stage structure and demonstration weights. Project forecasts replace every amount through proportional allocation; these figures are never payments."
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
end
