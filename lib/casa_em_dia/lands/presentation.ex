defmodule CasaEmDia.Lands.Presentation do
  @moduledoc "Portuguese labels and decimal display for land forms and summaries, shared without duplicating calculations in LiveViews."
  alias CasaEmDia.Lands.Analysis
  alias CasaEmDia.Lands.ProjectLand
  alias Decimal, as: D

  @labels %{
    subdivision_approval: "Aprovação do loteamento conferida?",
    urban_parameters: "Parâmetros urbanísticos conferidos?",
    environmental_restrictions: "Restrições ambientais verificadas e esclarecidas?",
    seller_records: "Documentação e pendências do vendedor verificadas?",
    closing_costs: "Custos de fechamento conferidos?",
    condominium_rules: "Regras e taxas do condomínio esclarecidas?"
  }

  @doc "Labels a known documentary check key."
  @spec check_label(atom() | String.t()) :: String.t()
  @string_labels Map.new(@labels, fn {key, label} -> {Atom.to_string(key), label} end)
  def check_label(key), do: Map.get(@string_labels, to_string(key), "Verificação inválida")

  @doc "Returns labeled choices for a dossier enum or checklist answer."
  @spec options(atom()) :: [{String.t(), atom()}]
  def options(:property_type),
    do: [
      {"Não informado", :unknown},
      {"Urbano", :urban},
      {"Condomínio", :condominium},
      {"Rural", :rural}
    ]

  def options(:solar_orientation),
    do: [
      {"Não informada", :unknown},
      {"Norte", :north},
      {"Nordeste", :northeast},
      {"Leste", :east},
      {"Sudeste", :southeast},
      {"Sul", :south},
      {"Sudoeste", :southwest},
      {"Oeste", :west},
      {"Noroeste", :northwest}
    ]

  def options(:availability),
    do: [{"A confirmar", :unknown}, {"Disponível", :available}, {"Indisponível", :unavailable}]

  def options(:individual_registration),
    do: [{"A confirmar", :unknown}, {"Sim", :yes}, {"Não", :no}]

  def options(:answer),
    do: [{"Pendente", :pending}, {"Sim", :yes}, {"Não", :no}, {"Não se aplica", :not_applicable}]

  @doc "Labels a validated enum choice."
  @spec label(atom(), atom()) :: String.t()
  def label(field, value),
    do: field |> options() |> Enum.find_value(fn {label, key} -> if key == value, do: label end)

  @doc "Formats a decimal in Portuguese, preserving unknown values."
  @spec number(D.t() | nil) :: String.t()
  def number(nil), do: "Aguardando informação"

  def number(value) do
    value
    |> D.round(2, :half_up)
    |> D.normalize()
    |> D.to_string(:normal)
    |> String.replace(".", ",")
  end

  @doc "Formats money with two decimal places and Brazilian separators."
  @spec money(Money.t() | nil) :: String.t()
  def money(nil), do: "Aguardando informação"

  def money(value), do: Money.to_string(value)

  @doc "Builds dashboard display values from a valid dossier or changeset; invalid input pauses the preview. Saved mode labels persisted results only."
  @spec dashboard(ProjectLand.t() | Ecto.Changeset.t(), boolean()) :: map()
  def dashboard(%Ecto.Changeset{valid?: false}, _saved?) do
    %{
      valid?: false,
      tone: :pending,
      status: "Diagnóstico pendente",
      explanation: "Preencha a área e corrija os campos inválidos antes de salvar.",
      total: "Aguardando informação",
      difference: "—",
      comparison: "Prévia pausada",
      comparison_tone: :pending,
      reference: "—",
      slope: "A confirmar",
      solar: "A confirmar",
      documents: "A confirmar",
      rows: []
    }
  end

  def dashboard(%Ecto.Changeset{} = changeset, saved?),
    do: changeset |> Ecto.Changeset.apply_changes() |> dashboard(saved?)

  def dashboard(%ProjectLand{} = land, saved?) do
    result = Analysis.calculate(land)
    {tone, status} = status(result.verdict, saved?)
    {difference, comparison, comparison_tone} = comparison(result.difference)

    %{
      valid?: true,
      tone: tone,
      status: status,
      explanation: result.verdict,
      total: money(result.total),
      difference: difference,
      comparison: comparison,
      comparison_tone: comparison_tone,
      reference: money(land.market_reference_price),
      slope: result.slope,
      solar: result.solar,
      documents:
        "#{length(land.checks) - result.negative - result.pending} de #{length(land.checks)} conferidos",
      rows: analysis_rows(land)
    }
  end

  defp status("Terreno seguro — classificação da planilha", true), do: {:good, "Terreno seguro"}

  defp status("Terreno seguro — classificação da planilha", false),
    do: {:good, "Sem alertas identificados"}

  defp status("Diagnóstico incompleto" <> _, _saved?), do: {:pending, "Diagnóstico incompleto"}
  defp status("Terreno inviável" <> _, _saved?), do: {:warning, "Terreno inviável pelo modelo"}
  defp status(_verdict, _saved?), do: {:warning, "Risco investigável"}

  defp comparison(nil), do: {"—", "Aguardando referência e custos", :pending}

  defp comparison(difference) do
    if Money.negative?(difference),
      do: {money(Money.abs(difference)), "Acima da referência de mercado", :warning},
      else: {money(difference), "Dentro da referência de mercado", :good}
  end

  @doc "Formats the calculated analysis as labeled values for the existing list component."
  @spec analysis_rows(ProjectLand.t()) :: [{String.t(), String.t()}]
  def analysis_rows(land) do
    result = Analysis.calculate(land)

    source =
      if result.rate_source == :informed,
        do: "Percentual informado",
        else: "Hipótese pela declividade"

    [
      {"Desconto sobre referência (%)", number(result.discount)},
      {"Respostas negativas", to_string(result.negative)},
      {"Verificações pendentes", to_string(result.pending)},
      {"Alerta de declividade", result.slope},
      {"Percentual de contenção/terraplenagem (%)", number(result.rate)},
      {"Origem do percentual", source},
      {"Custo estimado de contenção/terraplenagem", money(result.containment)},
      {"Água/esgoto considerado no cálculo", money(result.infrastructure)},
      {"Custo total de implantação estimado", money(result.total)},
      {"Diferença para referência", money(result.difference)},
      {"Alerta de orientação solar", result.solar},
      {"Veredito final", result.verdict},
      {"Resumo documental", result.summary}
    ]
  end
end
