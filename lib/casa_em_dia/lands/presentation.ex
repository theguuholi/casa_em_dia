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
  @spec money(D.t() | nil) :: String.t()
  def money(nil), do: "Aguardando informação"

  def money(value) do
    [integer, cents] =
      value |> D.round(2, :half_up) |> D.to_string(:normal) |> String.split(".")

    grouped = String.replace(integer, ~r/\B(?=(\d{3})+(?!\d))/, ".")
    "R$ #{grouped},#{String.pad_trailing(cents, 2, "0")}"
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
