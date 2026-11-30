defmodule CasaEmDia.Lands.PresentationTest do
  use ExUnit.Case, async: true
  alias CasaEmDia.Lands.Presentation
  alias CasaEmDia.Lands.ProjectLand

  test "formats decimals, unknown amounts and Brazilian currency without floats" do
    assert Presentation.number(nil) == "Aguardando informação"
    assert Presentation.number(Decimal.new("6.3")) == "6,3"
    assert Presentation.money(nil) == "Aguardando informação"
    assert Presentation.money(Money.new(30_000_000, :BRL)) == "R$ 300.000,00"
    assert Presentation.money(Money.new(150, :BRL)) == "R$ 1,50"
    assert Presentation.money(Money.new(-123_457, :BRL)) == "R$ -1.234,57"
  end

  test "labels every enum and accepts string check keys without creating atoms" do
    for field <- [
          :property_type,
          :solar_orientation,
          :availability,
          :individual_registration,
          :answer
        ],
        {label, value} <- Presentation.options(field) do
      assert Presentation.label(field, value) == label
    end

    assert Presentation.check_label(:closing_costs) == "Custos de fechamento conferidos?"
    assert Presentation.check_label("closing_costs") == "Custos de fechamento conferidos?"
    assert Presentation.check_label("invalid") == "Verificação inválida"
  end

  test "identifies supplied and assumed percentages in displayed results" do
    assert {"Origem do percentual", "Percentual informado"} in Presentation.analysis_rows(
             %ProjectLand{
               checks: [],
               containment_rate: Decimal.new(7)
             }
           )

    assert {"Origem do percentual", "Hipótese pela declividade"} in Presentation.analysis_rows(
             %ProjectLand{checks: []}
           )
  end
end
