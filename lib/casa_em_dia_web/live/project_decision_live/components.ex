defmodule CasaEmDiaWeb.ProjectDecisionLive.Components do
  @moduledoc "Page-local housing path form and comparison sections. Render inputs separately from read-only source references, without performing domain calculations in templates."
  use CasaEmDiaWeb, :html
  alias CasaEmDia.Decisions.Comparison
  alias CasaEmDia.Decisions.Decision
  alias CasaEmDia.Projects.Project

  @doc "Renders progressive decision inputs and source references with their editing links."
  attr :form, Phoenix.HTML.Form, required: true
  attr :references, :map, required: true
  attr :project, Project, required: true
  attr :status, :string, required: true
  @spec decision_form(map()) :: Phoenix.LiveView.Rendered.t()
  def decision_form(assigns) do
    ~H"""
    <.form
      for={@form}
      id="decision-form"
      phx-change="validate"
      phx-submit="validate"
      class="ui-panel min-w-0 p-6"
    >
      <h2 class="text-lg font-semibold">Dados para comparar</h2>
      <p
        id="decision-status"
        role="status"
        aria-live="polite"
        class="mt-2 text-xs leading-relaxed text-muted"
      >
        {@status}
      </p>
      <p
        :for={{field, error} <- @form.errors}
        :if={field in [:lock_version, :project_id]}
        role="alert"
        class="text-sm text-red-800"
      >
        {translate_error(error)}
      </p>
      <fieldset class="mt-6 space-y-4 border-t border-line pt-5">
        <legend class="pr-2 text-sm font-semibold">Imóveis e valores</legend>
        <.input
          field={@form[:ready_price]}
          id="decision-ready-price"
          label="Valor de imóvel pronto equivalente na região (R$)"
          inputmode="decimal"
          placeholder="0.00"
          phx-debounce="400"
        />
        <p class="mt-2 text-xs leading-relaxed text-muted">
          A compra inclui mais 4% de custo médio de fechamento.
        </p>
        <.input
          field={@form[:property_condition]}
          id="decision-condition"
          label="Estado do imóvel atual (se candidato a reforma)"
          type="select"
          prompt="Selecione"
          options={[{"Bom", :good}, {"Regular", :regular}, {"Ruim", :poor}]}
        />
        <.input
          id="reference-area"
          name="references[area]"
          value={Decimal.to_string(@references.area, :normal)}
          label="Metragem a reformar (m²)"
          readonly
          aria-describedby="area-reference-help"
        />
        <p class="mt-2 text-xs leading-relaxed text-muted" id="area-reference-help">
          Área construída estimada já definida em Ambientes.
          <.link id="edit-area-reference" class="text-link" navigate={~p"/projects/#{@project}/rooms"}>Editar em Ambientes</.link>
        </p>
        <.input
          id="reference-land"
          name="references[land_price]"
          value={@references.land_price}
          label="Valor do terreno (R$)"
          placeholder="Não informado"
          readonly
          aria-describedby="land-reference-help"
        />
        <p class="mt-2 text-xs leading-relaxed text-muted" id="land-reference-help">
          {if @references.land_price,
            do: "Valor já cadastrado em Terreno.",
            else: "Cadastre o valor na ficha de Terreno."}
          <.link id="edit-land-reference" class="text-link" navigate={~p"/projects/#{@project}/land"}>Ver Terreno</.link>
        </p>
      </fieldset>
      <fieldset class="mt-6 space-y-4 border-t border-line pt-5">
        <legend class="pr-2 text-sm font-semibold">Seu ponto de partida</legend>
        <.input
          field={@form[:has_land]}
          id="decision-has-land"
          label="Já tem terreno?"
          type="select"
          prompt="Selecione"
          options={[{"Sim", true}, {"Não", false}]}
        />
        <.input
          field={@form[:has_property]}
          id="decision-has-property"
          label="Já tem imóvel para reformar?"
          type="select"
          prompt="Selecione"
          options={[{"Sim", true}, {"Não", false}]}
        />
      </fieldset>
      <fieldset class="mt-6 space-y-4 border-t border-line pt-5">
        <legend class="pr-2 text-sm font-semibold">Sua rotina durante a obra</legend>
        <.input
          field={@form[:tolerance]}
          id="decision-tolerance"
          label="Tolerância a imprevisto"
          type="select"
          prompt="Selecione"
          options={[{"Baixa", :low}, {"Média", :medium}, {"Alta", :high}]}
        />
        <.input
          field={@form[:management_time]}
          id="decision-management-time"
          label="Disponibilidade de tempo para gerenciar obra"
          type="select"
          prompt="Selecione"
          options={[{"Sim", true}, {"Não", false}]}
        />
      </fieldset>
      <fieldset class="mt-6 space-y-4 border-t border-line pt-5">
        <legend class="pr-2 text-sm font-semibold">Se optar por esperar</legend>
        <.input
          field={@form[:monthly_rent]}
          id="decision-monthly-rent"
          label="Aluguel mensal estimado (R$)"
          inputmode="decimal"
          placeholder="0.00"
          phx-debounce="400"
        />
        <p class="mt-2 text-xs leading-relaxed text-muted">
          Considera seu prazo de {@project.target_months} meses para estar morando no imóvel.
        </p>
      </fieldset>
    </.form>
    """
  end

  @doc "Renders all four paths, including unavailable construction and the excluded rent-only scenario."
  attr :comparison, :map, required: true
  attr :decision, Decision, required: true
  attr :references, :map, required: true
  attr :project, Project, required: true
  @spec path_comparison(map()) :: Phoenix.LiveView.Rendered.t()
  def path_comparison(assigns) do
    ~H"""
    <div class="min-w-0" id="decision-comparison">
      <section class="mb-7 rounded-xl bg-brand p-6 text-white" aria-labelledby="recommendation-title">
        <p class="text-sm">Recomendação automática</p>
        <h2 id="recommendation-title" class="my-3 text-2xl font-semibold">
          {if @comparison.recommendation,
            do:
              %{construction: "Construir", renovation: "Reformar", purchase: "Comprar pronto"}[
                @comparison.recommendation
              ],
            else: "Recomendação pendente"}
        </h2>
        <p :if={@comparison.recommendation} class="text-sm leading-relaxed">
          Menor custo estimado entre Construir, Reformar e Comprar. Esperar considera só aluguel e fica fora desta comparação.
        </p>
        <p :if={is_nil(@comparison.recommendation)} class="text-sm leading-relaxed">
          Informe se já tem terreno e imóvel para reformar, além do valor do imóvel pronto, para completar a comparação de custos.
        </p>
      </section>
      <h2 class="mb-4 text-xl font-semibold">Comparação dos 4 caminhos</h2>
      <div class="grid gap-3 md:grid-cols-3 lg:grid-cols-1 xl:grid-cols-3">
        <article class="ui-panel flex min-w-0 flex-col px-4 py-5" aria-labelledby="construction-title">
          <.icon name="hero-home" class="mb-4 h-8 w-8 text-brand" />
          <h3 id="construction-title" class="text-lg font-semibold">Construir</h3>
          <p class="mt-5 text-xs text-muted">Custo estimado</p>
          <p
            id="construction-cost"
            class="break-words text-xl font-semibold leading-snug tabular-nums"
          >
            {@comparison.construction || "Informe se tem terreno"}
          </p>
          <p
            :if={@decision.has_land == false and is_nil(@references.land_price)}
            id="missing-land-price"
            class="mt-3 text-sm text-amber-900"
          >
            O terreno ainda não tem valor cadastrado. O custo exibido não inclui sua compra; preencha em Terreno antes de decidir.
          </p>
          <.link
            id="construction-budget-link"
            navigate={~p"/projects/#{@project}/budget"}
            class="text-link text-sm mt-2"
          >Ver Orçamento real</.link>
          <div class="mt-5 border-t border-line pt-4 text-xs text-muted">
            <span>Prazo estimado</span><strong
              class="mt-1 block text-sm text-ink"
              id="construction-duration"
            >Aguardando cronograma</strong>
          </div>
          <details class="mt-auto pt-4">
            <summary class="min-h-11 cursor-pointer content-center text-sm font-semibold text-brand">
              O que está incluído
            </summary>
            <p class="mt-2 text-sm leading-relaxed text-muted">
              Inclui reserva técnica e custos ocultos do CUB. Soma o terreno automaticamente se você ainda não tem.
            </p>
            <p id="land-ownership-note" class="mt-2 text-sm leading-relaxed text-muted">
              <%= case @decision.has_land do %>
                <% true -> %>
                  Você já tem terreno; seu valor não será somado ao custo de construir.
                <% false -> %>
                  O valor cadastrado em Terreno é somado ao Orçamento real.
                <% nil -> %>
                  Informe se já tem terreno para definir se o valor deve entrar na construção.
              <% end %>
            </p>
          </details>
        </article>
        <article class="ui-panel flex min-w-0 flex-col px-4 py-5" aria-labelledby="renovation-title">
          <.icon name="hero-wrench-screwdriver" class="mb-4 h-8 w-8 text-brand" />
          <h3 id="renovation-title" class="text-lg font-semibold">Reformar</h3>
          <p class="mt-5 text-xs text-muted">Custo estimado</p>
          <p
            id="renovation-cost"
            class={
              if @comparison.renovation,
                do: "break-words text-xl font-semibold leading-snug tabular-nums",
                else: "text-sm font-semibold leading-relaxed"
            }
          >
            <%= cond do %>
              <% @comparison.renovation -> %>
                {@comparison.renovation}
              <% @decision.has_property == false -> %>
                Não se aplica
              <% true -> %>
                Informe se tem imóvel
            <% end %>
          </p>
          <div class="mt-5 border-t border-line pt-4 text-xs text-muted">
            <span>Prazo estimado</span><strong
              class="mt-1 block text-sm text-ink"
              id="renovation-duration"
            >Não informado</strong>
          </div>
          <p :if={@decision.has_property == false} class="mt-2 text-xs leading-relaxed text-muted">
            Você não tem imóvel para reformar.
          </p>
          <details class="mt-auto pt-4">
            <summary class="min-h-11 cursor-pointer content-center text-sm font-semibold text-brand">
              Quando se aplica
            </summary>
            <p class="mt-2 text-sm leading-relaxed text-muted">
              Já inclui 30% de contingência. Fica sem custo se você não tem imóvel para reformar — reforma pressupõe imóvel seu.
            </p>
            <p class="mt-2 text-sm leading-relaxed text-muted">
              {Decimal.to_string(@references.area, :normal)} m² × {Money.new(
                Comparison.renovation_rate(@project.construction_standard) * 100
              )}/m² × 1,30.
            </p>
          </details>
        </article>
        <article class="ui-panel flex min-w-0 flex-col px-4 py-5" aria-labelledby="purchase-title">
          <.icon name="hero-key" class="mb-4 h-8 w-8 text-brand" />
          <h3 id="purchase-title" class="text-lg font-semibold">Comprar pronto</h3>
          <p class="mt-5 text-xs text-muted">Custo estimado</p>
          <p
            id="purchase-cost"
            class={
              if @comparison.purchase,
                do: "break-words text-xl font-semibold leading-snug tabular-nums",
                else: "text-sm font-semibold leading-relaxed"
            }
          >
            {@comparison.purchase || "Não informado"}
          </p>
          <div class="mt-5 border-t border-line pt-4 text-xs text-muted">
            <span>Prazo estimado</span><strong class="mt-1 block text-sm text-ink">Imediato</strong><p class="mt-2 text-sm leading-relaxed text-muted">
              Após aprovação de financiamento, se houver.
            </p>
          </div>
          <details class="mt-auto pt-4">
            <summary class="min-h-11 cursor-pointer content-center text-sm font-semibold text-brand">
              O que está incluído
            </summary>
            <p class="mt-2 text-sm leading-relaxed text-muted">
              Já inclui 4% de custo médio de fechamento (ITBI, escritura, registro, corretagem). Se sua região tiver taxas mais altas (até 8%), ajuste o cálculo à parte.
            </p>
          </details>
        </article>
      </div>
      <section
        class="mt-4 grid gap-x-5 gap-y-3 rounded-xl bg-paper p-6 sm:grid-cols-[minmax(0,1fr)_auto]"
        aria-labelledby="waiting-title"
      >
        <div>
          <h3 id="waiting-title" class="text-lg font-semibold">Esperar (alugar + investir)</h3><p class="mt-2 text-sm leading-relaxed text-muted">
            Aluguel durante o prazo declarado. Avalie este caminho separadamente.
          </p>
        </div>
        <div>
          <p class="break-words text-xl font-semibold leading-snug tabular-nums" id="waiting-cost">
            {@comparison.waiting || "Não informado"}
          </p><p class="mt-2 text-sm leading-relaxed text-muted">
            {@decision.monthly_rent || "Aluguel não informado"} × {@project.target_months} meses
          </p>
        </div>
        <details class="border-t border-line pt-2 sm:col-span-2">
          <summary class="min-h-11 cursor-pointer content-center text-sm font-semibold text-brand">
            Por que não entra na recomendação?
          </summary><p class="mt-2 text-sm leading-relaxed text-muted">
            Mede só o aluguel do prazo declarado, não é alternativa real de longo prazo — avalie separadamente, cruzando com a valorização esperada do imóvel na região.
          </p><p class="mt-2 text-sm leading-relaxed text-muted">
            Custo de oportunidade — compare com a valorização esperada do imóvel na sua região antes de decidir esperar.
          </p>
        </details>
      </section>
      <aside class="mt-6 flex gap-3 text-sm leading-relaxed">
        <.icon name="hero-information-circle" class="h-5 w-5 shrink-0" /><div>
          <strong>Menor custo não é a única variável</strong><p class="mt-2 text-sm leading-relaxed text-muted">
            Cruze com tolerância a imprevisto e disponibilidade de tempo antes de decidir.
          </p>
        </div>
      </aside>
      <.project_references project={@project} />
      <p class="mt-6 border-t border-line pt-5 text-sm text-muted">
        Reformar/comprar podem não precisar de terreno; se for construir, siga para o Diagnóstico do terreno.
      </p>
    </div>
    """
  end

  @doc "Shows the project-owned horizon and standard without duplicating their editable fields."
  attr :project, Project, required: true
  @spec project_references(map()) :: Phoenix.LiveView.Rendered.t()
  def project_references(assigns) do
    ~H"""
    <details class="mt-7 border-t border-line pt-4">
      <summary class="min-h-11 cursor-pointer content-center text-sm font-semibold text-brand">
        Dados do projeto usados na comparação
      </summary>
      <dl class="my-4 grid grid-cols-2 gap-4">
        <div>
          <dt class="text-xs leading-relaxed text-muted">Prazo para estar morando</dt><dd class="text-sm font-semibold">
            {@project.target_months} meses
          </dd>
        </div><div>
          <dt class="text-xs leading-relaxed text-muted">Padrão pretendido</dt><dd class="text-sm font-semibold">
            {%{low: "Econômico", normal: "Normal", high: "Alto"}[@project.construction_standard]}
          </dd>
        </div>
      </dl>
      <.link
        id="edit-project-reference"
        navigate={~p"/projects/#{@project}/edit"}
        class="text-link text-sm"
      >Editar dados do projeto</.link>
    </details>
    """
  end
end
