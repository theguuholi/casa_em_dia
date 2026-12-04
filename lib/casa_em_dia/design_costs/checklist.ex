defmodule CasaEmDia.DesignCosts.Checklist do
  @moduledoc "Fixed review prompts adapted for the six design disciplines. These are owner confirmations, not automatic document verification."
  @delivery %{
    "architecture" => [
      %{
        key: "1",
        label: "Plantas, cortes e fachadas recebidos",
        help: "Conferir a lista de entregáveis do contrato."
      },
      %{
        key: "2",
        label: "Detalhamentos executivos conferidos",
        help: "Esquadrias, níveis e detalhes previstos no escopo."
      },
      %{
        key: "3",
        label: "Necessidades e layout aprovados",
        help: "Conferir com o programa de ambientes."
      },
      %{
        key: "4",
        label: "Pendências e correções resolvidas",
        help: "Confirmar a versão final utilizada pelos complementares."
      },
      %{
        key: "5",
        label: "Documentação e aceite registrados",
        help: "Responsabilidade técnica e confirmação da entrega."
      }
    ],
    "structural" => [
      %{
        key: "1",
        label: "Dados e levantamentos conferidos",
        help: "Confirmar com o responsável os dados necessários."
      },
      %{
        key: "2",
        label: "Desenhos e detalhamentos recebidos",
        help: "Incluindo fundações, se contratadas."
      },
      %{
        key: "3",
        label: "Interfaces com os demais projetos conferidas",
        help: "Registrar interferências e correções."
      },
      %{
        key: "4",
        label: "Quantitativos contratados recebidos",
        help: "Conferir o que consta no escopo."
      },
      %{
        key: "5",
        label: "Versão final e responsabilidade técnica conferidas",
        help: "Registrar aceite após resolver as pendências."
      }
    ],
    "electrical" => [
      %{
        key: "1",
        label: "Pontos e equipamentos conferidos",
        help: "Validar com o layout e o uso dos ambientes."
      },
      %{
        key: "2",
        label: "Circuitos, quadros e detalhes recebidos",
        help: "Conforme o escopo contratado."
      },
      %{
        key: "3",
        label: "Interferências e correções resolvidas",
        help: "Conferir as interfaces com arquitetura e estrutura."
      },
      %{key: "4", label: "Entrega final conferida", help: "Identificar versão e responsável."}
    ],
    "plumbing" => [
      %{
        key: "1",
        label: "Sistemas contratados definidos",
        help: "Água, esgoto, pluviais e água quente, quando aplicável."
      },
      %{
        key: "2",
        label: "Desenhos e especificações recebidos",
        help: "Conferir entregáveis com o contratado."
      },
      %{
        key: "3",
        label: "Passagens e equipamentos compatibilizados",
        help: "Resolver interferências antes da execução."
      },
      %{key: "4", label: "Entrega final conferida", help: "Identificar versão e responsável."}
    ],
    "coordination" => [
      %{
        key: "1",
        label: "Versões das disciplinas reunidas",
        help: "Usar as revisões corretas para comparação."
      },
      %{
        key: "2",
        label: "Interferências registradas e distribuídas",
        help: "Cada pendência precisa de um responsável."
      },
      %{
        key: "3",
        label: "Correções conferidas",
        help: "Confirmar a resolução com os projetistas."
      },
      %{key: "4", label: "Conjunto final alinhado", help: "Identificar as versões liberadas."}
    ],
    "approvals" => [
      %{
        key: "1",
        label: "Levantamentos necessários recebidos",
        help: "Conferir relatórios e responsáveis."
      },
      %{
        key: "2",
        label: "Aprovações aplicáveis obtidas",
        help: "Prefeitura e condomínio, conforme o caso."
      },
      %{
        key: "3",
        label: "Exigências pendentes resolvidas",
        help: "Protocolo não significa aprovação."
      },
      %{
        key: "4",
        label: "Documentos e comprovantes organizados",
        help: "Taxa paga não significa licença emitida."
      }
    ]
  }
  @doc "Returns the shared pre-contract review checklist."
  @spec before() :: [map()]
  def before do
    [
      %{key: "responsible", label: "Responsável e registro profissional conferidos"},
      %{key: "scope", label: "Entregáveis, disciplinas incluídas e exclusões definidos"},
      %{key: "schedule", label: "Prazo, revisões e custos adicionais esclarecidos"},
      %{key: "price", label: "Preço e condições de pagamento definidos"},
      %{key: "contract", label: "Proposta e contrato conferidos"}
    ]
  end

  @doc "Returns delivery prompts for a catalog discipline; unknown keys are rejected."
  @spec delivery(String.t()) :: [map()]
  def delivery(key), do: Map.fetch!(@delivery, key)

  @doc "Returns each delivery prompt with its explicit confirmation and derives completion."
  @spec progress(String.t(), CasaEmDia.DesignCosts.Item.t()) :: map()
  def progress(key, item) do
    tasks = Enum.map(delivery(key), &Map.put(&1, :checked?, &1.key in item.delivery))
    count = Enum.count(tasks, & &1.checked?)

    %{
      tasks: tasks,
      count: count,
      complete?: count == length(tasks),
      next: Enum.find(tasks, &(not &1.checked?))
    }
  end
end
