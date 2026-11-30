defmodule CasaEmDiaWeb.CoreComponentsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest
  import CasaEmDiaWeb.CoreComponents

  alias Phoenix.LiveView.JS
  alias Phoenix.LiveView.LiveStream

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

  test "select keeps selected values, multiple field names, prompt and errors" do
    assigns = %{form: to_form(%{"rooms" => ["kitchen"]}, as: :house)}

    html =
      rendered_to_string(~H"""
      <.input
        field={@form[:rooms]}
        type="select"
        multiple
        label="Ambientes"
        options={[{"Cozinha", "kitchen"}, {"Sala", "living"}]}
        prompt="Escolha"
      />
      <.input
        id="stage"
        name="stage"
        type="select"
        value=""
        label="Etapa"
        options={[]}
        errors={["Escolha uma etapa"]}
      />
      """)

    dom = LazyHTML.from_fragment(html)

    assert [_] =
             dom |> LazyHTML.query("select[name='house[rooms][]'][multiple]") |> Enum.to_list()

    assert [_] = dom |> LazyHTML.query("option[value=kitchen][selected]") |> Enum.to_list()
    assert html =~ "Escolha uma etapa"
    assert html =~ "Escolha</option>"
  end

  test "textarea preserves escaped content, labels and validation errors" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.input id="notes" name="notes" type="textarea" label="Notas" value="<script>texto</script>" />
      <.input
        id="invalid"
        name="invalid"
        type="textarea"
        label="Notas"
        value=""
        errors={["Preencha as notas"]}
      />
      """)

    dom = LazyHTML.from_fragment(html)
    assert dom |> LazyHTML.query("#notes") |> LazyHTML.text() == "<script>texto</script>"
    assert [] = dom |> LazyHTML.query("script") |> Enum.to_list()
    assert [_] = dom |> LazyHTML.query("label[for=notes]") |> Enum.to_list()
    assert html =~ "Preencha as notas"
  end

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

  test "error translation filters fields and interpolates counts" do
    errors = [
      email: {"can't be blank", []},
      password: {"should be at least %{count} character(s)", [count: 12]}
    ]

    assert translate_errors(errors, :email) == ["can't be blank"]
    assert translate_errors(errors, :missing) == []
    assert [message] = translate_errors(errors, :password)
    assert message =~ "12"
  end
end
