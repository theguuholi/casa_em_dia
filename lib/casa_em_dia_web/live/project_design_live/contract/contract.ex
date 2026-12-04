defmodule CasaEmDiaWeb.ProjectDesignLive.Contract do
  use CasaEmDiaWeb, :live_component
  alias CasaEmDia.DesignCosts

  @impl true
  def update(assigns, socket) do
    {:ok,
     socket
     |> assign(assigns)
     |> assign_new(:form, fn ->
       to_form(DesignCosts.change_item(assigns.item.agreement, assigns.item.key, %{}),
         as: :agreement
       )
     end)
     |> assign_new(:error, fn -> nil end)}
  end

  @impl true
  def handle_event("save_agreement", %{"agreement" => attrs}, socket) do
    case DesignCosts.save_item(
           socket.assigns.current_scope,
           socket.assigns.project.id,
           socket.assigns.item.key,
           Map.take(attrs, ["responsible", "due_on", "contracted", "notes"])
         ) do
      {:ok, agreement} ->
        send(self(), {__MODULE__, :saved})

        {:noreply,
         assign(socket,
           form:
             to_form(DesignCosts.change_item(agreement, socket.assigns.item.key, %{}),
               as: :agreement
             )
         )}

      {:error, changeset} ->
        {:noreply, assign(socket, form: to_form(changeset, as: :agreement))}
    end
  end

  @impl true
  def handle_event("review", %{"review" => values}, socket) do
    checked = for {key, "true"} <- values, do: key

    case DesignCosts.save_item(
           socket.assigns.current_scope,
           socket.assigns.project.id,
           socket.assigns.item.key,
           %{"before" => checked}
         ) do
      {:ok, _} ->
        send(self(), {__MODULE__, :reviewed})
        {:noreply, assign(socket, error: nil)}

      {:error, _} ->
        {:noreply,
         assign(socket, error: "Não foi possível salvar a conferência. Recarregue a página.")}
    end
  end
end
