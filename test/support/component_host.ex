defmodule CasaEmDiaWeb.ComponentHost do
  @moduledoc "Test-only host for inspecting isolated function-component HTML with LiveViewTest selectors. It has no events, page loading or persistence."
  use Phoenix.LiveView, layout: false

  @impl true
  def mount(_params, %{"module" => module, "component" => component, "props" => props}, socket) do
    {:ok, assign(socket, module: module, component: component, props: props)}
  end

  @impl true
  def render(assigns) do
    apply(assigns.module, assigns.component, [Map.put(assigns.props, :__changed__, nil)])
  end
end
