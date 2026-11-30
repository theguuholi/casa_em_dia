defmodule CasaEmDiaWeb.InputComponentsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest
  import CasaEmDiaWeb.InputComponents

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
