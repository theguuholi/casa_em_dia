defmodule CasaEmDia.Lands.Presentation do
  @moduledoc "Portuguese labels and decimal display for land forms and summaries, shared without duplicating calculations in LiveViews."
  alias CasaEmDia.Lands.Analysis
  alias CasaEmDia.Lands.ProjectLand
  alias Decimal, as: D

  @labels %{
    subdivision_approval: "Loteamento aprovado pela prefeitura?",
    urban_parameters: "Parâmetros urbanísticos (Guia Amarela) conferidos?",
    environmental_restrictions: "Terreno fora de Área de Preservação Permanente (APP)?",
    seller_records: "Vendedor sem pendências judiciais relevantes?",
    closing_costs: "Custo de fechamento (ITBI, escritura, registro) já conferido?",
    condominium_rules: "Natureza do condomínio (taxa obrigatória) esclarecida?"
  }

  @doc "Labels a known documentary check key."
  @spec check_label(atom() | String.t()) :: String.t()
  @string_labels Map.new(@labels, fn {key, label} -> {Atom.to_string(key), label} end)
  def check_label(key), do: Map.get(@string_labels, to_string(key), "Verificação inválida")

  @doc "Returns labeled choices for a dossier enum or checklist answer."
  @spec options(atom()) :: [{String.t(), atom()}]
  def options(:property_type),
    do: [
      {"", :unknown},
      {"Condomínio", :condominium},
      {"Loteamento", :subdivision},
      {"Bairro tradicional", :traditional_neighborhood}
    ]

  def options(:solar_orientation),
    do: [{"", :unknown}, {"Norte", :north}, {"Sul", :south}, {"Leste", :east}, {"Oeste", :west}]

  def options(:individual_registration), do: [{"", :unknown}, {"Sim", :yes}, {"Não", :no}]
  def options(:answer), do: [{"", :pending}, {"Sim", :yes}, {"Não", :no}]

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

  def money(value),
    do:
      Money.to_string(value,
        separator: ".",
        delimiter: ",",
        symbol_space: true,
        minus_sign_first: false
      )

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
      documents: "—",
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
      documents: to_string(result.negative),
      rows: analysis_rows(land)
    }
  end

  defp status("Terreno seguro", _saved?), do: {:good, "Terreno seguro"}

  defp status("Aguardando custo base" <> _, _saved?), do: {:pending, "Aguardando aba 5"}

  defp status("Terreno inviável" <> _, _saved?),
    do: {:warning, "Terreno inviável — declividade ilegal"}

  defp status(_verdict, _saved?), do: {:warning, "Risco investigável"}

  defp comparison(nil), do: {"—", "Aguardando referência e custos", :pending}

  defp comparison(difference) do
    if Money.negative?(difference),
      do: {money(difference), "Acima da referência de mercado", :warning},
      else: {money(difference), "Dentro da referência de mercado", :good}
  end

  @doc "Formats the calculated analysis as labeled values for the existing list component."
  @spec analysis_rows(ProjectLand.t()) :: [{String.t(), String.t()}]
  def analysis_rows(land) do
    result = Analysis.calculate(land)

    [
      {"Desconto real em relação ao mercado",
       if(result.discount, do: number(result.discount) <> "%", else: "")},
      {"Total de itens marcados Não (checklist jurídico)", to_string(result.negative)},
      {"Alerta de declividade", result.slope},
      {"Percentual de custo de contenção/terraplenagem (sobre o custo base da obra)",
       if(result.rate, do: number(result.rate), else: "N/A — inviável")},
      {"Custo estimado de contenção (R$)", money(result.containment)},
      {"Custo real total de implantação (R$)", money(result.total)},
      {"Diferença vs. valor de mercado (R$)", money(result.difference)},
      {"Alerta de orientação solar", result.solar},
      {"Veredito final", result.verdict}
    ]
  end
end
