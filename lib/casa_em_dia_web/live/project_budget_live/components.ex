defmodule CasaEmDiaWeb.ProjectBudgetLive.Components do
  @moduledoc "Page-local budget sections: financial summary, linked sources, cost composition and editable assumptions. Calculations belong to Budgets.Estimate."
  use CasaEmDiaWeb, :html
  alias CasaEmDia.Budgets.Estimate

  @doc "Shows the total and compares it with optional project capital, distinguishing missing data from zero."
  attr :estimate, :map, required: true
  attr :project, CasaEmDia.Projects.Project, required: true
  @spec budget_summary(map()) :: Phoenix.LiveView.Rendered.t()
  def budget_summary(assigns) do
    ~H"""
    <section class="budget-summary" aria-label="Resumo do orçamento">
      <div class="budget-total-panel">
        <p>Custo total real da obra</p><p id="budget-total" class="budget-total">
          {Estimate.money(@estimate.total)}
        </p><p>Construção, custos adicionais e reserva técnica.</p>
      </div>
      <div class="budget-capital-panel">
        <h2>Seu capital disponível</h2><p id="budget-capital" class="budget-amount">
          {@project.available_capital || "Não informado"}
        </p><.link
          id="budget-edit-capital"
          navigate={~p"/projects/#{@project}/edit"}
          class="text-link text-sm"
        >Editar em Dados do projeto</.link>
      </div>
      <div class="budget-gap-panel">
        <h2>Capital − custo total</h2>
        <p id="budget-difference" class="budget-amount">
          {Estimate.money(@estimate.difference) || "Aguardando capital"}
        </p>
        <p id="budget-situation" class="budget-situation">
          <%= case @estimate.sufficient? do %>
            <% true -> %>
              Capital suficiente
            <% false -> %>
              Faltam {Estimate.money(Decimal.abs(@estimate.difference))}
            <% nil -> %>
              Informe o capital para saber se há diferença a cobrir.
          <% end %>
        </p>
      </div>
    </section>
    """
  end

  @doc "Shows current area, location, standard and worksheet reference factors without allowing duplicate edits."
  attr :estimate, :map, required: true
  attr :project, CasaEmDia.Projects.Project, required: true
  @spec budget_sources(map()) :: Phoenix.LiveView.Rendered.t()
  def budget_sources(assigns) do
    ~H"""
    <section class="budget-sources" aria-labelledby="budget-sources-title">
      <h2 id="budget-sources-title">A base do seu orçamento</h2>
      <dl>
        <div>
          <dt>Área construída</dt><dd id="budget-area">
            {Decimal.to_string(@estimate.area, :normal)} m²
          </dd><.link id="budget-edit-area" navigate={~p"/projects/#{@project}/rooms"}>Editar em Ambientes</.link>
        </div>
        <div>
          <dt>Estado e padrão pretendido</dt><dd id="budget-state">
            {@project.city.state.name} · {%{low: "Econômico", normal: "Normal", high: "Alto"}[
              @project.construction_standard
            ]}
          </dd><.link id="budget-edit-project" navigate={~p"/projects/#{@project}/edit"}>Editar no projeto</.link>
        </div>
        <div>
          <dt>CUB regional de referência</dt><dd id="budget-cub">{@estimate.cub}/m²</dd><p>
            Referência da planilha
          </p>
        </div>
        <div>
          <dt>Fator de acabamento</dt><dd id="budget-finish">
            {Decimal.to_string(@estimate.finish_factor)}×
          </dd><p>Conforme o padrão pretendido</p>
        </div>
      </dl>
      <p
        :if={@project.city.state.abbreviation not in ["SP", "SC"]}
        id="budget-national-reference"
        class="budget-help"
      >
        Para estados fora de SP/SC, usamos a Média Nacional. Confirme o valor exato no Sinduscon do seu estado antes de fechar orçamento.
      </p>
      <p class="budget-help">
        CUB é índice de mercado, não orçamento. Isto é só a superestrutura — os itens abaixo são o que o CUB deixa de fora.
      </p>
    </section>
    """
  end

  @doc "Displays the complete worksheet cost composition and exposes the calculation basis."
  attr :estimate, :map, required: true
  @spec cost_breakdown(map()) :: Phoenix.LiveView.Rendered.t()
  def cost_breakdown(assigns) do
    ~H"""
    <section class="budget-breakdown" aria-labelledby="budget-breakdown-title">
      <h2 id="budget-breakdown-title">Como o total é composto</h2>
      <dl class="budget-cost-list">
        <div>
          <dt>Custo base da construção<small>Área construída × CUB × acabamento</small></dt><dd id="budget-base">
            {Estimate.money(@estimate.base)}
          </dd>
        </div>
        <div>
          <dt>Honorários de projeto<small>Área construída × honorários por m²</small></dt><dd id="budget-fees">
            {Estimate.money(@estimate.fees)}
          </dd>
        </div>
        <div>
          <dt>Fundação especial<small>Percentual sobre o custo base</small></dt><dd id="budget-foundation">
            {Estimate.money(@estimate.foundation)}
          </dd>
        </div>
        <div>
          <dt>Taxas legais e regularização<small>Alvará, Habite-se, ISS, INSS/SERO</small></dt><dd id="budget-legal">
            {Estimate.money(@estimate.legal)}
          </dd>
        </div>
        <div class="budget-subtotal">
          <dt>Subtotal antes da reserva técnica</dt><dd id="budget-subtotal">
            {Estimate.money(@estimate.subtotal)}
          </dd>
        </div>
        <div class="budget-reserve-row">
          <dt>
            Reserva técnica<small><span id="budget-reserve-percent">{Decimal.to_string(
              @estimate.reserve_percent
            )}%</span>
            sobre o subtotal</small>
          </dt><dd id="budget-reserve">{Estimate.money(@estimate.reserve)}</dd>
        </div>
      </dl>
      <details>
        <summary>Por que incluir a reserva?</summary><p>
          Essa reserva não é para reformar melhor — é para o imprevisto que você ainda não sabe que vai acontecer.
        </p><p>
          O percentual segue o tipo de obra, o padrão e, para reforma, a idade do imóvel. Os totais são calculados antes do arredondamento para centavos.
        </p>
      </details>
    </section>
    """
  end

  @doc "Renders autosaved CUB exclusions and the worksheet reserve inputs; derived percentages stay read-only."
  attr :form, Phoenix.HTML.Form, required: true
  attr :estimate, :map, required: true
  attr :status, :string, required: true
  @spec budget_form(map()) :: Phoenix.LiveView.Rendered.t()
  def budget_form(assigns) do
    ~H"""
    <.form
      for={@form}
      id="budget-form"
      phx-change="validate"
      phx-submit="validate"
      class="budget-form"
    >
      <h2>Ajustar o orçamento</h2>
      <p id="budget-save-status" role="status" aria-live="polite" class="budget-help">{@status}</p>
      <p
        :for={{field, error} <- @form.errors}
        :if={field in [:project_id, :lock_version]}
        role="alert"
        class="text-sm text-red-800"
      >
        {translate_error(error)}
      </p>
      <fieldset>
        <legend>Custos que o CUB não inclui</legend>
        <.input
          field={@form[:fee_per_m2]}
          id="budget-fee-input"
          label="Honorários de projeto (R$/m²)"
          inputmode="decimal"
          placeholder="0.00"
          phx-debounce="400"
        />
        <.input
          field={@form[:foundation_percent]}
          id="budget-foundation-input"
          type="number"
          min="0"
          max="100"
          step="0.0001"
          label="Fundação especial (% do custo base)"
          phx-debounce="400"
        />
        <.input
          field={@form[:legal_percent]}
          id="budget-legal-input"
          type="number"
          min="0"
          max="100"
          step="0.0001"
          label="Taxas legais e regularização (% do custo base)"
          phx-debounce="400"
        />
      </fieldset>
      <fieldset>
        <legend>Reserva técnica</legend>
        <.input
          field={@form[:work_type]}
          id="budget-work-type"
          type="select"
          label="Tipo de obra"
          options={[{"Construção nova", :new_construction}, {"Reforma", :renovation}]}
        />
        <.input
          field={@form[:property_age]}
          id="budget-property-age"
          type="select"
          label="Idade do imóvel (só se for reforma)"
          options={[
            {"Não se aplica (obra nova)", :not_applicable},
            {"Até 20 anos", :up_to_20},
            {"Acima de 20 anos", :over_20}
          ]}
          disabled={@form[:work_type].value in [:new_construction, "new_construction"]}
        />
        <.input
          id="budget-reserve-reference"
          name="reference_reserve"
          value={Decimal.to_string(@estimate.reserve_percent)}
          label="Reserva técnica recomendada (%)"
          readonly
        />
        <p class="budget-help">
          Construção nova: 10%, 13,5% ou 15%, conforme o padrão. Reforma: 17,5% até 20 anos ou 22,5% acima de 20 anos.
        </p>
      </fieldset>
    </.form>
    """
  end
end
