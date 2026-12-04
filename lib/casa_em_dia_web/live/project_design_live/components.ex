defmodule CasaEmDiaWeb.ProjectDesignLive.Components do
  @moduledoc "Presentation sections for project design: summaries, delivery progress and URL-driven item navigation. Forms and persistence belong to their LiveComponents."
  use CasaEmDiaWeb, :html
  alias CasaEmDia.Projects.Project

  @doc "Shows estimated, paid and contracted totals without conflating them."
  attr :summary, :map, required: true
  @spec financial_summary(map()) :: Phoenix.LiveView.Rendered.t()
  def financial_summary(assigns) do
    ~H"""
    <dl class="ui-panel mb-6 grid overflow-hidden divide-y divide-line sm:grid-cols-3 sm:divide-y-0">
      <.summary_metric
        id="design-planned"
        label="Total previsto da etapa"
        value={@summary.planned_total}
        description="Honorários + estimativas dos complementares"
      />
      <.summary_metric
        id="design-actual"
        label="Gasto da etapa"
        value={@summary.actual}
        description="Pagamentos registrados, separados das entregas."
        highlighted
      />
      <.summary_metric
        id="design-contracted"
        label="Total contratado"
        value={@summary.contracted_total}
        description={"#{@summary.contracted_count} de #{length(@summary.items)} itens com valor informado."}
      />
    </dl>
    """
  end

  @doc "Shows delivery completion and the next outstanding check."
  attr :summary, :map, required: true
  @spec stage_progress(map()) :: Phoenix.LiveView.Rendered.t()
  def stage_progress(assigns) do
    ~H"""
    <div class="my-6 flex items-center gap-4">
      <.progress_ring
        id="design-progress-ring"
        count={@summary.completed_count}
        total={length(@summary.items)}
        label="Projetos e aprovações"
      />
      <div>
        <h2 id="design-progress" class="ui-heading" role="status">
          {if @summary.completed?, do: "Etapa concluída", else: "Projetos em andamento"} · {@summary.completed_count}/{length(
            @summary.items
          )}
        </h2><p class="ui-help">Confira as entregas dentro de cada item para concluir a etapa.</p>
      </div>
    </div>
    <p
      :if={@summary.next_item}
      id="design-next"
      class="mb-5 border-l-4 border-amber-600 bg-amber-50 p-4 text-sm text-amber-950"
    >
      <strong>Próxima conferência:</strong> {@summary.next_item.name} · {@summary.next_item.progress.next.label}
    </p>
    """
  end

  @doc "Displays preserved historical checks without treating them as new approvals."
  attr :checks, :list, required: true
  attr :checked, :list, required: true
  @spec legacy_checklist(map()) :: Phoenix.LiveView.Rendered.t()
  def legacy_checklist(assigns) do
    ~H"""
    <section
      :if={@checked != []}
      id="legacy-checklist"
      class="ui-panel ui-panel-body mb-6"
      aria-label="Conferências anteriores"
    >
      <h2 class="ui-heading">Conferências anteriores</h2><p class="ui-help mt-2">
        Suas marcações anteriores foram preservadas. Confira agora as entregas detalhadas de cada disciplina.
      </p>
      <ul class="mt-2 text-sm">
        <li
          :for={check <- @checks}
          :if={check.key in @checked}
        >
          <.icon name="hero-check" class="h-4 w-4" />{check.label}
        </li>
      </ul>
    </section>
    """
  end

  @doc "Shows item status, financial reference and URL-driven expansion."
  attr :item, :map, required: true
  attr :project, Project, required: true
  attr :query, :map, required: true
  attr :expanded, :boolean, required: true
  @spec item_header(map()) :: Phoenix.LiveView.Rendered.t()
  def item_header(assigns) do
    ~H"""
    <div class="flex flex-wrap items-center justify-between gap-4 p-5">
      <div class="min-w-0">
        <h2 class="ui-heading">{@item.name}</h2><p
          id={"status-#{@item.key}"}
          class="ui-caption mt-1"
        >
          {item_status(@item)} · {@item.progress.count}/{length(@item.progress.tasks)} entregas conferidas
        </p>
      </div>
      <div class="flex flex-wrap items-center gap-6">
        <div>
          <p class="ui-caption">Previsto</p><p id={"planned-#{@item.key}"} class="font-semibold">
            {@item.planned}
          </p>
        </div>
        <div>
          <p class="ui-caption">Pago</p><p
            id={"actual-#{@item.key}"}
            class={["font-semibold", @item.excess && "text-red-700"]}
          >
            {@item.actual}
          </p>
        </div>
        <.link
          id={"toggle-#{@item.key}"}
          patch={toggle_path(@project, @query, @item.key, @expanded)}
          aria-expanded={to_string(@expanded)}
          aria-controls={"panel-#{@item.key}"}
          class="ui-action-link"
        >{if @expanded, do: "Recolher", else: "Abrir"}<.icon
          name={if @expanded, do: "hero-chevron-up", else: "hero-chevron-down"}
          class="h-4 w-4"
        /></.link>
      </div>
    </div>
    <p
      :if={@item.excess}
      id={"excess-#{@item.key}"}
      role="alert"
      class="mx-5 mb-4 rounded-lg bg-red-50 p-3 text-sm text-red-800"
    >
      Este item ultrapassou a referência em {@item.excess}. O pagamento permanece registrado.
    </p>
    """
  end

  @doc "Links to the item sections while preserving the current calendar query."
  attr :item, :map, required: true
  attr :project, Project, required: true
  attr :query, :map, required: true
  attr :active_tab, :string, required: true
  @spec item_tabs(map()) :: Phoenix.LiveView.Rendered.t()
  def item_tabs(assigns) do
    ~H"""
    <nav
      aria-label={"Informações de #{@item.name}"}
      class="mb-5 flex flex-wrap gap-5 border-b border-line"
    >
      <.link
        :for={
          {tab, label} <- [
            {"before", "Antes de contratar"},
            {"delivery", "Conferir entrega"},
            {"payments", "Pagamentos"}
          ]
        }
        id={"tab-#{@item.key}-#{tab}"}
        patch={~p"/projects/#{@project}/design-costs?#{Map.put(@query, "tab", tab)}"}
        aria-current={if @active_tab == tab, do: "page", else: nil}
        class={[
          "min-h-11 py-3 text-sm font-semibold",
          if(@active_tab == tab, do: "border-b-2 border-brand text-brand", else: "text-muted")
        ]}
      >{label}</.link>
    </nav>
    """
  end

  defp item_status(item) do
    cond do
      item.progress.complete? -> "Concluído"
      item.progress.count > 0 -> "Em conferência"
      item.agreement.contracted -> "Em desenvolvimento"
      true -> "A contratar"
    end
  end

  defp toggle_path(project, query, key, expanded) do
    query = Map.put(query, "item", if(expanded, do: "none", else: key))
    ~p"/projects/#{project}/design-costs?#{query}"
  end
end
