defmodule CasaEmDiaWeb.ProjectDesignLive.Index do
  use CasaEmDiaWeb, :live_view
  import CasaEmDiaWeb.ProjectDesignLive.Components
  alias CasaEmDia.DesignCosts
  alias CasaEmDiaWeb.ProjectDesignLive.{Contract, Delivery, Payments}

  @impl true
  def mount(_params, _session, socket), do: {:ok, socket}

  @impl true
  def handle_params(%{"project_id" => id} = params, _url, socket) do
    summary = DesignCosts.summary(socket.assigns.current_scope, id)
    {item, tab, editing} = resolve_selection(params, summary, socket.assigns.current_scope)

    query =
      params |> Map.take(["start_date", "checked"]) |> Map.merge(%{"item" => item, "tab" => tab})

    {:noreply,
     socket
     |> assign(
       query: query,
       active_item: item,
       active_tab: tab,
       calendar_params:
         params
         |> Map.take(["start_date", "checked"])
         |> Map.merge(%{"project_id" => id, "selected" => "1"}),
       editing: editing,
       page_title: "Projetos e aprovações — #{summary.project.name}"
     )
     |> assign(summary: summary)}
  end

  @impl true
  def handle_info({Payments, :updated}, socket) do
    {:noreply,
     socket
     |> put_flash(:info, "Gasto atualizado.")
     |> push_patch(
       to: ~p"/projects/#{socket.assigns.summary.project}/design-costs?#{socket.assigns.query}",
       replace: true
     )}
  end

  @impl true
  def handle_info({component, event}, socket)
      when component in [Contract, Delivery, Payments] and event in [:reviewed, :saved, :created] do
    summary = DesignCosts.summary(socket.assigns.current_scope, socket.assigns.summary.project.id)
    socket = assign(socket, summary: summary)

    socket =
      case event do
        :saved -> put_flash(socket, :info, "Dados da contratação salvos.")
        :created -> put_flash(socket, :info, "Gasto registrado.")
        :reviewed -> socket
      end

    {:noreply, socket}
  end

  defp resolve_selection(params, summary, scope) do
    keys = Enum.map(summary.items, & &1.key)
    requested = Map.get(params, "item", "architecture")
    item = if requested in ["none" | keys], do: requested, else: "architecture"
    tab = if params["tab"] in ~w(before delivery payments), do: params["tab"], else: "delivery"

    editing =
      if params["edit"],
        do: DesignCosts.get_expense!(scope, summary.project.id, params["edit"])

    item = if editing, do: Atom.to_string(editing.item), else: item
    tab = if editing, do: "payments", else: tab

    {item, tab, editing}
  end
end
