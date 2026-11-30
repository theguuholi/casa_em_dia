defmodule CasaEmDiaWeb.DataComponentsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest
  import CasaEmDiaWeb.DataComponents

  alias Phoenix.LiveView.JS
  alias Phoenix.LiveView.LiveStream

  test "table renders row identifiers, click actions and action slots" do
    assigns = %{rows: [%{id: 7, name: "Fundação"}]}

    html =
      rendered_to_string(~H"""
      <.table
        id="stages"
        rows={@rows}
        row_id={&"stage-#{&1.id}"}
        row_click={&JS.push("open", value: %{id: &1.id})}
      >
        <:col :let={stage} label="Etapa">{stage.name}</:col>
        <:action :let={stage}><a href={"/stages/#{stage.id}"}>Consultar</a></:action>
      </.table>
      """)

    dom = LazyHTML.from_fragment(html)
    assert dom |> LazyHTML.query("#stage-7 td") |> LazyHTML.text() =~ "Fundação"
    assert [_] = dom |> LazyHTML.query("#stage-7 td[phx-click]") |> Enum.to_list()
    assert [_] = dom |> LazyHTML.query("#stage-7 a[href='/stages/7']") |> Enum.to_list()
  end

  test "stream table uses stream row IDs and maps items for slots" do
    assigns = %{rows: LiveStream.new(:stages, 0, [%{id: 1, name: "Projeto"}], [])}

    html =
      rendered_to_string(~H"""
      <.table id="stages" rows={@rows} row_item={fn {_id, item} -> item end}>
        <:col :let={stage} label="Etapa">{stage.name}</:col>
      </.table>
      """)

    dom = LazyHTML.from_fragment(html)
    assert [_] = dom |> LazyHTML.query("#stages[phx-update=stream] #stages-1") |> Enum.to_list()
    assert dom |> LazyHTML.query("#stages-1") |> LazyHTML.text() =~ "Projeto"
  end
end
