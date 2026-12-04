defmodule CasaEmDiaWeb.ProjectDesignLive.Index do
  use CasaEmDiaWeb, :live_view
  alias CasaEmDia.DesignCosts

  @impl true
  def mount(_params, _session, socket), do: {:ok, socket}

  @impl true
  def handle_params(%{"project_id" => id} = params, _url, socket) do
    summary = DesignCosts.summary(socket.assigns.current_scope, id)
    keys = Enum.map(summary.items, & &1.key)
    requested = Map.get(params, "item", "architecture")
    item = if requested in ["none" | keys], do: requested, else: "architecture"
    tab = if params["tab"] in ~w(before delivery payments), do: params["tab"], else: "delivery"

    editing =
      if params["edit"],
        do: DesignCosts.get_expense!(socket.assigns.current_scope, id, params["edit"])

    item = if editing, do: Atom.to_string(editing.item), else: item
    tab = if editing, do: "payments", else: tab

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
  def handle_info({CasaEmDiaWeb.ProjectDesignLive.Payments, :updated}, socket) do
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
      when component in [
             CasaEmDiaWeb.ProjectDesignLive.Contract,
             CasaEmDiaWeb.ProjectDesignLive.Delivery,
             CasaEmDiaWeb.ProjectDesignLive.Payments
           ] and event in [:reviewed, :saved, :created] do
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
end
