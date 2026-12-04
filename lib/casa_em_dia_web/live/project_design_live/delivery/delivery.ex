defmodule CasaEmDiaWeb.ProjectDesignLive.Delivery do
  use CasaEmDiaWeb, :live_component
  alias CasaEmDia.DesignCosts

  @impl true
  def update(assigns, socket),
    do: {:ok, socket |> assign(assigns) |> assign_new(:error, fn -> nil end)}

  @impl true
  def handle_event("review", %{"review" => values}, socket) do
    checked = for {key, "true"} <- values, do: key

    case DesignCosts.save_item(
           socket.assigns.current_scope,
           socket.assigns.project.id,
           socket.assigns.item.key,
           %{"delivery" => checked}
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
