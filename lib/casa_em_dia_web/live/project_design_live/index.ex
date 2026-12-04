defmodule CasaEmDiaWeb.ProjectDesignLive.Index do
  use CasaEmDiaWeb, :live_view
  alias CasaEmDia.DesignCosts

  @impl true
  def mount(%{"project_id" => id}, _session, socket) do
    summary = DesignCosts.summary(socket.assigns.current_scope, id)

    forms =
      Map.new(
        summary.items,
        &{&1.key, to_form(DesignCosts.change_expense(&1.key, %{}), as: :expense)}
      )

    {:ok,
     assign(socket,
       summary: summary,
       forms: forms,
       page_title: "Projetos e aprovações — #{summary.project.name}"
     )}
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

  defp assign_form(socket, item, changeset) do
    assign(socket, forms: Map.put(socket.assigns.forms, item, to_form(changeset, as: :expense)))
  end
end
