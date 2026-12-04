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
       edit_form:
         if(editing,
           do:
             to_form(DesignCosts.change_payment(socket.assigns.current_scope, editing, %{}),
               as: :expense
             )
         ),
       page_title: "Projetos e aprovações — #{summary.project.name}"
     )
     |> assign_summary(summary)}
  end

  @impl true
  def handle_event("save_agreement", %{"item" => key, "agreement" => attrs}, socket) do
    case DesignCosts.save_item(
           socket.assigns.current_scope,
           socket.assigns.summary.project.id,
           key,
           Map.take(attrs, ["responsible", "due_on", "contracted", "notes"])
         ) do
      {:ok, _} ->
        {:noreply,
         socket |> refresh_summary() |> put_flash(:info, "Dados da contratação salvos.")}

      {:error, changeset} ->
        {:noreply,
         assign(socket,
           agreement_forms:
             Map.put(socket.assigns.agreement_forms, key, to_form(changeset, as: :agreement))
         )}
    end
  end

  @impl true
  def handle_event("review", %{"item" => key, "group" => group, "review" => values}, socket)
      when group in ["before", "delivery"] do
    checked = for {key, "true"} <- values, do: key

    case DesignCosts.save_item(
           socket.assigns.current_scope,
           socket.assigns.summary.project.id,
           key,
           %{group => checked}
         ) do
      {:ok, _} ->
        {:noreply,
         assign(socket,
           summary:
             DesignCosts.summary(socket.assigns.current_scope, socket.assigns.summary.project.id)
         )}

      {:error, _} ->
        {:noreply,
         put_flash(socket, :error, "Não foi possível salvar a conferência. Recarregue a página.")}
    end
  end

  @impl true
  def handle_event("register", %{"item" => item, "expense" => attrs}, socket) do
    case DesignCosts.create_expense(
           socket.assigns.current_scope,
           socket.assigns.summary.project.id,
           item,
           attrs
         ) do
      {:ok, _expense} ->
        summary =
          DesignCosts.summary(socket.assigns.current_scope, socket.assigns.summary.project.id)

        {:noreply,
         socket
         |> assign(summary: summary)
         |> assign_form(item, DesignCosts.change_expense(item, %{}))
         |> put_flash(:info, "Gasto registrado.")}

      {:error, changeset} ->
        {:noreply, assign_form(socket, item, changeset)}
    end
  end

  @impl true
  def handle_event("save_edit", %{"expense" => attrs}, socket) do
    case DesignCosts.update_expense(socket.assigns.current_scope, socket.assigns.editing, attrs) do
      {:ok, _expense} ->
        {:noreply,
         socket
         |> put_flash(:info, "Gasto atualizado.")
         |> push_patch(
           to:
             ~p"/projects/#{socket.assigns.summary.project}/design-costs?#{socket.assigns.query}",
           replace: true
         )}

      {:error, changeset} ->
        {:noreply, assign(socket, edit_form: to_form(changeset, as: :expense))}
    end
  end

  defp refresh_summary(socket) do
    assign_summary(
      socket,
      DesignCosts.summary(socket.assigns.current_scope, socket.assigns.summary.project.id)
    )
  end

  defp assign_summary(socket, summary) do
    forms =
      Map.new(
        summary.items,
        &{&1.key, to_form(DesignCosts.change_expense(&1.key, %{}), as: :expense)}
      )

    agreement_forms =
      Map.new(
        summary.items,
        &{&1.key, to_form(DesignCosts.change_item(&1.agreement, &1.key, %{}), as: :agreement)}
      )

    assign(socket, summary: summary, forms: forms, agreement_forms: agreement_forms)
  end

  defp assign_form(socket, item, changeset) do
    assign(socket, forms: Map.put(socket.assigns.forms, item, to_form(changeset, as: :expense)))
  end
end
