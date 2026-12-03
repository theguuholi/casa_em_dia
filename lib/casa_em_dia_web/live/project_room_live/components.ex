defmodule CasaEmDiaWeb.ProjectRoomLive.Components do
  @moduledoc """
  Page-local sections for editing a project's rooms. The LiveView owns form
  state and persistence; these components render the editor, area summary and
  room creation form using the application's shared inputs and buttons.
  """
  use CasaEmDiaWeb, :html

  @doc "Renders the autosaving room editor, validation feedback and undo action."
  attr :form, Phoenix.HTML.Form, required: true
  attr :summary, :map, required: true
  attr :typologies, :list, required: true
  attr :status, :string, required: true
  attr :can_undo?, :boolean, required: true
  attr :idle_ids, :list, required: true
  @spec program_form(map()) :: Phoenix.LiveView.Rendered.t()
  def program_form(assigns) do
    ~H"""
    <.form
      for={@form}
      id="program-form"
      phx-change="validate"
      phx-submit="validate"
    >
      <.room_summary form={@form} summary={@summary} typologies={@typologies} />
      <div class="my-4 text-sm text-muted" role="status" aria-live="polite">
        <span class="hidden phx-change-loading:inline">Salvando…</span><span
          id="save-status"
          class="phx-change-loading:hidden"
        >{@status}</span>
      </div>
      <p :for={{_field, error} <- @form.errors} class="mb-4 text-sm text-red-800" role="alert">
        {translate_error(error)}
      </p>
      <div :if={@can_undo?} class="mb-4 flex flex-wrap items-center gap-3" id="room-undo">
        <span class="text-sm">Ambiente removido da lista.</span>
        <.button type="button" id="undo-remove" phx-click="undo">Desfazer</.button>
      </div>
      <div
        :if={@form[:rooms].value == []}
        id="rooms-empty"
        class="rounded-xl border border-dashed border-line p-8 text-center"
      >
        <h2 class="mb-2 text-lg font-semibold">Quais ambientes sua casa precisa ter?</h2>
        <p class="text-muted">
          Adicione um ambiente abaixo. Escolha uma sugestão ou escreva um nome.
        </p>
      </div>
      <%!-- section>form>div#rooms-list>fieldset#room-UUID>legend+div --%>
      <div id="rooms-list" class="space-y-4">
        <.inputs_for :let={room} field={@form[:rooms]}>
          <fieldset id={"room-#{room[:id].value}"} class="ui-panel min-w-0 p-4 sm:p-5">
            <legend class="sr-only">Ambiente {room.index + 1}</legend>
            <div class="grid items-start gap-4 sm:grid-cols-2 lg:grid-cols-[minmax(0,2fr)_minmax(0,1.4fr)_minmax(0,1fr)_minmax(0,1fr)_44px]">
              <div class="min-w-0">
                <.input
                  field={room[:name]}
                  id={"room-#{room[:id].value}-name"}
                  label="Ambiente"
                  maxlength="80"
                  phx-debounce="400"
                />
              </div>
              <div class="min-w-0">
                <.input
                  field={room[:priority]}
                  id={"room-#{room[:id].value}-priority"}
                  label="Prioridade"
                  type="select"
                  options={[{"Necessidade", :need}, {"Desejo", :wish}]}
                />
              </div>
              <div class="min-w-0">
                <.input
                  field={room[:frequency]}
                  id={"room-#{room[:id].value}-frequency"}
                  label="Dias por semana"
                  type="number"
                  min="0"
                  max="7"
                  step="1"
                  placeholder="—"
                  phx-debounce="400"
                />
              </div>
              <div class="min-w-0">
                <.input
                  field={room[:area]}
                  id={"room-#{room[:id].value}-area"}
                  label="Área útil (m²)"
                  inputmode="decimal"
                  placeholder="—"
                  phx-debounce="400"
                />
              </div>
              <.button
                type="button"
                variant="danger"
                class="self-end px-3"
                id={"remove-room-#{room[:id].value}"}
                phx-click="remove"
                phx-value-id={room[:id].value}
                aria-label={"Excluir ambiente #{room.index + 1}"}
              >
                <.icon name="hero-trash" class="h-5 w-5" /><span class="sm:sr-only">Excluir</span>
              </.button>
            </div>
            <p :if={room[:id].value in @idle_ids} role="note" class="mt-3 text-sm text-amber-900">
              Pouco uso previsto: vale reservar esse espaço para um desejo usado menos de 2 dias por semana?
            </p>
          </fieldset>
        </.inputs_for>
      </div>
    </.form>
    """
  end

  @doc "Renders saved area totals and the construction type field within the program form."
  attr :form, Phoenix.HTML.Form, required: true
  attr :summary, :map, required: true
  attr :typologies, :list, required: true
  @spec room_summary(map()) :: Phoenix.LiveView.Rendered.t()
  def room_summary(assigns) do
    ~H"""
    <section
      class="grid gap-6 rounded-xl border border-line bg-accent p-5 sm:grid-cols-2 sm:p-6"
      aria-labelledby="area-title"
    >
      <div>
        <h2 id="area-title" class="text-sm font-semibold">Área construída estimada</h2>
        <p class="my-2 text-4xl font-semibold tabular-nums">
          <span id="built-area">{@summary.built}</span> <span class="text-lg">m²</span>
        </p>
        <p class="text-sm">
          <span id="useful-area">{@summary.useful}</span> m² úteis × {@summary.factor}
        </p>
      </div>
      <div>
        <.input
          field={@form[:typology]}
          id="program-typology"
          type="select"
          label="Tipo de construção"
          options={@typologies}
        />
        <details class="mt-2 text-sm">
          <summary class="min-h-11 cursor-pointer py-2">Como a área é calculada</summary>
          <p class="max-w-prose leading-relaxed">
            Somamos as áreas informadas e aplicamos o fator do tipo de construção para estimar paredes e circulação. Não conte o mesmo espaço em dois ambientes. Zero e campos vazios não acrescentam área.
          </p>
        </details>
      </div>
    </section>
    """
  end

  @doc "Renders the form for adding a suggested or custom room."
  attr :form, Phoenix.HTML.Form, required: true
  attr :suggestions, :list, required: true
  @spec add_room(map()) :: Phoenix.LiveView.Rendered.t()
  def add_room(assigns) do
    ~H"""
    <section aria-labelledby="add-title" class="ui-panel mt-6 p-5 sm:p-6">
      <h2 id="add-title" class="text-lg font-semibold">Adicionar ambiente</h2>
      <p class="mt-1 text-sm text-muted">
        Use nomes separados para quarto, banheiro e closet. As sugestões são opcionais.
      </p>
      <.form
        for={@form}
        id="add-room-form"
        phx-change="new-room-change"
        phx-submit="add"
        class="mt-4 flex flex-col gap-3 sm:flex-row sm:items-end"
      >
        <div class="min-w-0 flex-1">
          <.input
            field={@form[:name]}
            id="new-room-name"
            label="Nome do ambiente"
            list="room-suggestions"
            placeholder="Escolha ou digite, ex.: Ateliê"
            required
            maxlength="80"
            autocomplete="off"
          />
          <datalist id="room-suggestions"><option :for={name <- @suggestions} value={name} /></datalist>
        </div>
        <.button type="submit" id="add-room" phx-disable-with="Adicionando…">Adicionar ambiente</.button>
      </.form>
    </section>
    """
  end
end
