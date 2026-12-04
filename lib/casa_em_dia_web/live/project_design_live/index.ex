defmodule CasaEmDiaWeb.ProjectDesignLive.Index do
  use CasaEmDiaWeb, :live_view
  alias CasaEmDia.DesignCosts

  @impl true
  def mount(%{"project_id" => id} = params, _session, socket) do
    summary = DesignCosts.summary(socket.assigns.current_scope, id)

    forms =
      Map.new(
        summary.items,
        &{&1.key, to_form(DesignCosts.change_expense(&1.key, %{}), as: :expense)}
      )

    {:ok,
     assign(socket,
       summary: summary,
       calendar_params:
         params
         |> Map.take(["start_date", "checked"])
         |> Map.merge(%{"project_id" => id, "selected" => "1"}),
       forms: forms,
       editing: nil,
       edit_form: nil,
       open_history: nil,
       page_title: "Projetos e aprovações — #{summary.project.name}"
     )}
  end

  @impl true
  def handle_event("change_checklist", %{"checklist" => values}, socket) do
    scope = socket.assigns.current_scope
    project_id = socket.assigns.summary.project.id
    DesignCosts.save_checklist(scope, project_id, values)
    {:noreply, assign(socket, summary: DesignCosts.summary(scope, project_id))}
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
         |> assign(summary: summary, open_history: item)
         |> assign_form(item, DesignCosts.change_expense(item, %{}))
         |> put_flash(:info, "Gasto registrado.")}

      {:error, changeset} ->
        {:noreply, assign_form(socket, item, changeset)}
    end
  end

  @impl true
  def handle_event("edit", %{"id" => id}, socket) do
    scope = socket.assigns.current_scope
    expense = DesignCosts.get_expense!(scope, socket.assigns.summary.project.id, id)

    {:noreply,
     assign(socket,
       summary: DesignCosts.summary(scope, socket.assigns.summary.project.id),
       editing: expense,
       edit_form: to_form(DesignCosts.change_payment(scope, expense, %{}), as: :expense),
       open_history: Atom.to_string(expense.item)
     )}
  end

  @impl true
  def handle_event("save_edit", %{"expense" => attrs}, socket) do
    case DesignCosts.update_expense(socket.assigns.current_scope, socket.assigns.editing, attrs) do
      {:ok, _expense} ->
        summary =
          DesignCosts.summary(socket.assigns.current_scope, socket.assigns.summary.project.id)

        {:noreply,
         socket
         |> assign(summary: summary, editing: nil, edit_form: nil)
         |> put_flash(:info, "Gasto atualizado.")}

      {:error, changeset} ->
        {:noreply, assign(socket, edit_form: to_form(changeset, as: :expense))}
    end
  end

  @impl true
  def handle_event("cancel_edit", _params, socket) do
    {:noreply, assign(socket, editing: nil, edit_form: nil)}
  end

  defp assign_form(socket, item, changeset) do
    assign(socket, forms: Map.put(socket.assigns.forms, item, to_form(changeset, as: :expense)))
  end
end
