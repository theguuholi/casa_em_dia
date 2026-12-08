defmodule CasaEmDiaWeb.ProjectDesignLive.Payments do
  use CasaEmDiaWeb, :live_component
  alias CasaEmDia.DesignCosts

  @impl true
  def update(assigns, socket) do
    previous = socket.assigns[:editing]
    changed? = is_nil(previous) or is_nil(assigns.editing) or previous.id != assigns.editing.id
    assigns = if changed?, do: assigns, else: Map.put(assigns, :editing, previous)

    socket =
      socket
      |> assign(assigns)
      |> assign_new(:form, fn ->
        to_form(DesignCosts.change_expense(assigns.item.key, %{}), as: :expense)
      end)

    socket =
      if changed? do
        assign(socket,
          edit_form:
            if(assigns.editing,
              do:
                to_form(DesignCosts.change_payment(assigns.current_scope, assigns.editing, %{}),
                  as: :expense
                )
            )
        )
      else
        socket
      end

    {:ok, socket}
  end

  @impl true
  def handle_event("register", %{"expense" => attrs}, socket) do
    case DesignCosts.create_expense(
           socket.assigns.current_scope,
           socket.assigns.project.id,
           socket.assigns.item.key,
           attrs
         ) do
      {:ok, _} ->
        send(self(), {__MODULE__, :created})

        {:noreply,
         assign(socket,
           form: to_form(DesignCosts.change_expense(socket.assigns.item.key, %{}), as: :expense)
         )}

      {:error, changeset} ->
        {:noreply, assign(socket, form: to_form(changeset, as: :expense))}
    end
  end

  @impl true
  def handle_event("save_edit", %{"expense" => attrs}, socket) do
    case DesignCosts.update_expense(socket.assigns.current_scope, socket.assigns.editing, attrs) do
      {:ok, _} ->
        send(self(), {__MODULE__, :updated})
        {:noreply, socket}

      {:error, changeset} ->
        {:noreply, assign(socket, edit_form: to_form(changeset, as: :expense))}
    end
  end
end
