defmodule CasaEmDiaWeb.ModalComponentsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest
  import CasaEmDiaWeb.ModalComponents

  alias Phoenix.LiveView.JS

  test "modal exposes accessible dialog and cancel commands" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.modal id="confirm" show on_cancel={JS.push("cancel")}>
        <h2 id="confirm-title">Confirmar compra</h2>
        <p id="confirm-description">Revise os valores.</p>
      </.modal>
      """)

    dom = LazyHTML.from_fragment(html)

    assert [_] =
             dom |> LazyHTML.query("#confirm [role=dialog][aria-modal=true]") |> Enum.to_list()

    assert [_] = dom |> LazyHTML.query("#confirm-content #confirm-title") |> Enum.to_list()
    assert [_] = dom |> LazyHTML.query("#confirm-container[phx-key=escape]") |> Enum.to_list()
    assert html =~ "cancel"
    assert html =~ "phx-mounted"
  end

  test "modal commands manage visibility, scroll lock and focus" do
    assert Enum.any?(show_modal("confirm").ops, fn
             ["focus_first", %{to: "#confirm-content"}] -> true
             _ -> false
           end)

    assert Enum.any?(hide_modal("confirm").ops, fn
             ["pop_focus", _] -> true
             _ -> false
           end)
  end
end
