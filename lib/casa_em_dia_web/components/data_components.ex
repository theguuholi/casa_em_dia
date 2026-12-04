defmodule CasaEmDiaWeb.DataComponents do
  @moduledoc """
  Tables, streamed rows and description lists for displaying structured data.
  """
  use Phoenix.Component
  use Gettext, backend: CasaEmDiaWeb.Gettext
  import CasaEmDiaWeb.CoreComponents, only: [icon: 1]

  @doc "Renders one label, value and description inside a definition-list summary. Highlighting changes presentation only."
  attr :id, :string, default: nil
  attr :label, :string, required: true
  attr :value, :any, required: true
  attr :description, :string, required: true
  attr :highlighted, :boolean, default: false
  @spec summary_metric(map()) :: Phoenix.LiveView.Rendered.t()
  def summary_metric(assigns) do
    ~H"""
    <div class={["min-w-0 p-5", @highlighted && "bg-brand text-white"]}>
      <dt class={if @highlighted, do: "text-sm", else: "ui-caption"}>{@label}</dt>
      <dd id={@id} class="ui-stat mt-2">{@value}</dd>
      <dd class={if @highlighted, do: "mt-2 text-xs", else: "ui-caption mt-2"}>{@description}</dd>
    </div>
    """
  end

  @doc "Displays bounded completion as an accessible ring with a count or completion check. Empty totals remain neutral."
  attr :id, :string, required: true
  attr :count, :integer, required: true
  attr :total, :integer, required: true
  attr :label, :string, required: true
  attr :size, :string, default: "normal", values: ~w(normal compact)
  attr :ring_id, :string, default: nil

  @spec progress_ring(map()) :: Phoenix.LiveView.Rendered.t()
  def progress_ring(assigns) do
    total = max(assigns.total, 0)
    count = assigns.count |> max(0) |> min(total)

    assigns =
      assign(assigns,
        count: count,
        total: total,
        percentage: if(total > 0, do: count * 100 / total, else: 0.0),
        complete?: total > 0 and count == total
      )

    ~H"""
    <div
      id={@id}
      role="img"
      aria-label={"#{@count} de #{@total} itens concluídos: #{@label}"}
      class={[
        "relative shrink-0 text-brand",
        if(@size == "compact", do: "h-9 w-9", else: "h-16 w-16")
      ]}
    >
      <svg viewBox="0 0 40 40" class="h-full w-full -rotate-90" aria-hidden="true">
        <circle
          cx="20"
          cy="20"
          r="17"
          fill="none"
          stroke="currentColor"
          stroke-width="3"
          class="text-line"
        />
        <circle
          id={@ring_id || "#{@id}-ring"}
          cx="20"
          cy="20"
          r="17"
          fill="none"
          stroke="currentColor"
          stroke-width="3"
          pathLength="100"
          stroke-dasharray={"#{@percentage} 100"}
          stroke-linecap="round"
        />
      </svg>
      <span
        aria-hidden="true"
        class={[
          "absolute inset-0 flex items-center justify-center font-semibold",
          if(@size == "compact", do: "text-[10px]", else: "text-sm")
        ]}
      >
        <.icon
          :if={@complete?}
          name="hero-check"
          class={if @size == "compact", do: "h-4 w-4", else: "h-6 w-6"}
        />
        <span :if={not @complete?}>{@count}/{@total}</span>
      </span>
    </div>
    """
  end

  @doc ~S"""
  Renders a table with generic styling.

  ## Examples

      <.table id="users" rows={@users}>
        <:col :let={user} label="id">{user.id}</:col>
        <:col :let={user} label="username">{user.username}</:col>
      </.table>
  """
  attr :id, :string, required: true
  attr :rows, :list, required: true
  attr :row_id, :any, default: nil, doc: "the function for generating the row id"
  attr :row_click, :any, default: nil, doc: "the function for handling phx-click on each row"

  attr :row_item, :any,
    default: &Function.identity/1,
    doc: "the function for mapping each row before calling the :col and :action slots"

  slot :col, required: true do
    attr :label, :string
  end

  slot :action, doc: "the slot for showing user actions in the last table column"

  def table(assigns) do
    assigns =
      with %{rows: %Phoenix.LiveView.LiveStream{}} <- assigns do
        assign(assigns, row_id: assigns.row_id || fn {id, _item} -> id end)
      end

    ~H"""
    <div class="overflow-y-auto px-4 sm:overflow-visible sm:px-0">
      <table class="w-[40rem] mt-11 sm:w-full">
        <thead class="text-sm text-left leading-6 text-muted">
          <tr>
            <th :for={col <- @col} class="p-0 pb-4 pr-6 font-normal">{col[:label]}</th>
            <th :if={@action != []} class="relative p-0 pb-4">
              <span class="sr-only">{gettext("Actions")}</span>
            </th>
          </tr>
        </thead>
        <tbody
          id={@id}
          phx-update={match?(%Phoenix.LiveView.LiveStream{}, @rows) && "stream"}
          class="relative divide-y divide-line border-t border-line text-sm leading-6 text-ink"
        >
          <tr :for={row <- @rows} id={@row_id && @row_id.(row)} class="group hover:bg-zinc-50">
            <td
              :for={{col, i} <- Enum.with_index(@col)}
              phx-click={@row_click && @row_click.(row)}
              class={["relative p-0", @row_click && "hover:cursor-pointer"]}
            >
              <div class="block py-4 pr-6">
                <span class="absolute -inset-y-px right-0 -left-4 group-hover:bg-zinc-50 sm:rounded-l-xl" />
                <span class={["relative", i == 0 && "font-semibold text-ink"]}>
                  {render_slot(col, @row_item.(row))}
                </span>
              </div>
            </td>
            <td :if={@action != []} class="relative w-14 p-0">
              <div class="relative whitespace-nowrap py-4 text-right text-sm font-medium">
                <span class="absolute -inset-y-px -right-4 left-0 group-hover:bg-zinc-50 sm:rounded-r-xl" />
                <span
                  :for={action <- @action}
                  class="relative ml-4 font-semibold leading-6 text-ink hover:text-ink"
                >
                  {render_slot(action, @row_item.(row))}
                </span>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  @doc """
  Renders a data list.

  ## Examples

      <.list>
        <:item title="Title">{@post.title}</:item>
        <:item title="Views">{@post.views}</:item>
      </.list>
  """
  slot :item, required: true do
    attr :title, :string, required: true
  end

  def list(assigns) do
    ~H"""
    <dl class="mt-10 divide-y divide-line break-words text-sm leading-6">
      <div
        :for={item <- @item}
        class="flex flex-col gap-1 py-4 sm:flex-row sm:gap-8"
      >
        <dt class="min-w-0 text-muted sm:w-1/4 sm:flex-none">{item.title}</dt>
        <dd class="min-w-0 text-ink">{render_slot(item)}</dd>
      </div>
    </dl>
    """
  end
end
