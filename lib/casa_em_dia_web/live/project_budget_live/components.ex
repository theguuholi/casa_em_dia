defmodule CasaEmDiaWeb.ProjectBudgetLive.Components do
  @moduledoc "Page-local budget sections: financial summary, linked sources, cost composition and editable assumptions. Calculations belong to Budgets.Estimate."
  use CasaEmDiaWeb, :html
  alias CasaEmDia.Budgets.Estimate
  alias CasaEmDia.Projects.Project

  @doc "Shows the total and compares it with optional project capital, distinguishing missing data from zero."
  attr :estimate, :map, required: true
  attr :project, Project, required: true
  @spec budget_summary(map()) :: Phoenix.LiveView.Rendered.t()
  def budget_summary(assigns) do
    ~H"""
    <section
      class="ui-panel mb-7 grid overflow-hidden sm:grid-cols-2 xl:grid-cols-[1.25fr_1fr_1fr]"
      aria-label="Resumo do orçamento"
    >
      <div class="min-w-0 bg-brand p-6 text-white sm:col-span-2 xl:col-span-1">
        <p class="text-sm">Custo total real da obra</p><p
          id="budget-total"
          class="my-2 break-words text-3xl font-semibold leading-snug tabular-nums"
        >
          {Estimate.money(@estimate.total)}
        </p><p class="text-sm">Construção, custos adicionais e reserva técnica.</p>
      </div>
      <div class="min-w-0 p-6">
        <h2 class="text-sm font-semibold text-muted">Seu capital disponível</h2><p
          id="budget-capital"
          class="my-2 break-words text-2xl font-semibold tabular-nums"
        >
          {@project.available_capital || "Não informado"}
        </p><.link
          id="budget-edit-capital"
          navigate={~p"/projects/#{@project}/edit"}
          class="text-link text-sm"
        >Editar em Dados do projeto</.link>
      </div>
      <div class="min-w-0 border-t border-line p-6 sm:border-l sm:border-t-0">
        <h2 class="text-sm font-semibold text-muted">Capital − custo total</h2>
        <p id="budget-difference" class="my-2 break-words text-2xl font-semibold tabular-nums">
          {Estimate.money(@estimate.difference) || "Aguardando capital"}
        </p>
        <p id="budget-situation" class="text-sm leading-relaxed">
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
  attr :project, Project, required: true
  @spec budget_sources(map()) :: Phoenix.LiveView.Rendered.t()
  def budget_sources(assigns) do
    ~H"""
    <section class="ui-panel min-w-0 p-6" aria-labelledby="budget-sources-title">
      <h2 id="budget-sources-title" class="text-lg font-semibold">A base do seu orçamento</h2>
      <dl class="my-5 grid gap-x-6 gap-y-5 sm:grid-cols-2">
        <div>
          <dt class="text-xs leading-relaxed text-muted">Área construída</dt><dd
            id="budget-area"
            class="my-1 font-semibold"
          >
            {Decimal.to_string(@estimate.area, :normal)} m²
          </dd><.link
            class="text-link text-xs"
            id="budget-edit-area"
            navigate={~p"/projects/#{@project}/rooms"}
          >Editar em Ambientes</.link>
        </div>
        <div>
          <dt class="text-xs leading-relaxed text-muted">Estado e padrão pretendido</dt><dd
            id="budget-state"
            class="my-1 font-semibold"
          >
            {@project.city.state.name} · {%{low: "Econômico", normal: "Normal", high: "Alto"}[
              @project.construction_standard
            ]}
          </dd><.link
            class="text-link text-xs"
            id="budget-edit-project"
            navigate={~p"/projects/#{@project}/edit"}
          >Editar no projeto</.link>
        </div>
        <div>
          <dt class="text-xs leading-relaxed text-muted">CUB regional de referência</dt><dd
            id="budget-cub"
            class="my-1 font-semibold"
          >
            {@estimate.cub}/m²
          </dd><p class="text-xs leading-relaxed text-muted">
            Referência da planilha
          </p>
        </div>
        <div>
          <dt class="text-xs leading-relaxed text-muted">Fator de acabamento</dt><dd
            id="budget-finish"
            class="my-1 font-semibold"
          >
            {Decimal.to_string(@estimate.finish_factor)}×
          </dd><p class="text-xs leading-relaxed text-muted">Conforme o padrão pretendido</p>
        </div>
      </dl>
      <p
        :if={@project.city.state.abbreviation not in ["SP", "SC"]}
        id="budget-national-reference"
        class="mt-3 text-xs leading-relaxed text-muted"
      >
        Para estados fora de SP/SC, usamos a Média Nacional. Confirme o valor exato no Sinduscon do seu estado antes de fechar orçamento.
      </p>
      <p class="mt-3 text-xs leading-relaxed text-muted">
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
    <section class="ui-panel mt-5 min-w-0 p-6" aria-labelledby="budget-breakdown-title">
      <h2 id="budget-breakdown-title" class="text-lg font-semibold">Como o total é composto</h2>
      <dl class="mt-5">
        <div class="flex flex-col justify-between gap-2 border-t border-line py-4 text-sm sm:flex-row sm:gap-4">
          <dt>
            Custo base da construção<small class="mt-1 block text-xs leading-relaxed text-muted">Área construída × CUB × acabamento</small>
          </dt><dd id="budget-base" class="break-words font-semibold tabular-nums sm:text-right">
            {Estimate.money(@estimate.base)}
          </dd>
        </div>
        <div class="flex flex-col justify-between gap-2 border-t border-line py-4 text-sm sm:flex-row sm:gap-4">
          <dt>
            Honorários de projeto<small class="mt-1 block text-xs leading-relaxed text-muted">Área construída × honorários por m²</small>
          </dt><dd id="budget-fees" class="break-words font-semibold tabular-nums sm:text-right">
            {Estimate.money(@estimate.fees)}
          </dd>
        </div>
        <div class="flex flex-col justify-between gap-2 border-t border-line py-4 text-sm sm:flex-row sm:gap-4">
          <dt>
            Fundação especial<small class="mt-1 block text-xs leading-relaxed text-muted">Percentual sobre o custo base</small>
          </dt><dd id="budget-foundation" class="break-words font-semibold tabular-nums sm:text-right">
            {Estimate.money(@estimate.foundation)}
          </dd>
        </div>
        <div class="flex flex-col justify-between gap-2 border-t border-line py-4 text-sm sm:flex-row sm:gap-4">
          <dt>
            Taxas legais e regularização<small class="mt-1 block text-xs leading-relaxed text-muted">Alvará, Habite-se, ISS, INSS/SERO</small>
          </dt><dd id="budget-legal" class="break-words font-semibold tabular-nums sm:text-right">
            {Estimate.money(@estimate.legal)}
          </dd>
        </div>
        <div class="font-semibold flex flex-col justify-between gap-2 border-t border-line py-4 text-sm sm:flex-row sm:gap-4">
          <dt>Subtotal antes da reserva técnica</dt><dd
            id="budget-subtotal"
            class="break-words font-semibold tabular-nums sm:text-right"
          >
            {Estimate.money(@estimate.subtotal)}
          </dd>
        </div>
        <div class="mt-1 rounded-lg bg-accent p-4 flex flex-col justify-between gap-2 text-sm sm:flex-row sm:gap-4">
          <dt>
            Reserva técnica<small class="mt-1 block text-xs leading-relaxed text-muted"><span id="budget-reserve-percent">{Decimal.to_string(
              @estimate.reserve_percent
            )}%</span>
            sobre o subtotal</small>
          </dt><dd id="budget-reserve" class="break-words font-semibold tabular-nums sm:text-right">
            {Estimate.money(@estimate.reserve)}
          </dd>
        </div>
      </dl>
      <details class="mt-3">
        <summary class="min-h-11 cursor-pointer content-center text-sm font-semibold text-brand">
          Por que incluir a reserva?
        </summary><p class="mt-2 text-sm leading-relaxed text-muted">
          Essa reserva não é para reformar melhor — é para o imprevisto que você ainda não sabe que vai acontecer.
        </p><p class="mt-2 text-sm leading-relaxed text-muted">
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
      class="ui-panel min-w-0 p-6"
    >
      <h2 class="text-lg font-semibold">Ajustar o orçamento</h2>
      <p
        id="budget-save-status"
        role="status"
        aria-live="polite"
        class="mt-3 text-xs leading-relaxed text-muted"
      >
        {@status}
      </p>
      <p
        :for={{field, error} <- @form.errors}
        :if={field in [:project_id, :lock_version]}
        role="alert"
        class="text-sm text-red-800"
      >
        {translate_error(error)}
      </p>
      <fieldset class="mt-6 space-y-4 border-t border-line pt-5">
        <legend class="pr-2 text-sm font-semibold">Custos que o CUB não inclui</legend>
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
      <fieldset class="mt-6 space-y-4 border-t border-line pt-5">
        <legend class="pr-2 text-sm font-semibold">Reserva técnica</legend>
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
        <p class="mt-3 text-xs leading-relaxed text-muted">
          Construção nova: 10%, 13,5% ou 15%, conforme o padrão. Reforma: 17,5% até 20 anos ou 22,5% acima de 20 anos.
        </p>
      </fieldset>
    </.form>
    """
  end
end
