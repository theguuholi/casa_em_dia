defmodule CasaEmDiaWeb.CoreComponentsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest
  import CasaEmDiaWeb.CoreComponents
  import CasaEmDiaWeb.DataComponents

  test "list and back link render their content and navigation target" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.list>
        <:item title="Etapa">Projeto</:item>
      </.list>
      <.back navigate="/">Voltar para casa</.back>
      """)

    dom = LazyHTML.from_fragment(html)
    assert dom |> LazyHTML.query("dt") |> LazyHTML.text() == "Etapa"
    assert dom |> LazyHTML.query("dd") |> LazyHTML.text() == "Projeto"

    assert dom |> LazyHTML.query("a[href='/'][data-phx-link=redirect]") |> LazyHTML.text() =~
             "Voltar para casa"
  end
end
