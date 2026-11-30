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
          :individual_registration,
          :answer
        ],
        {label, value} <- Presentation.options(field) do
      assert Presentation.label(field, value) == label
    end

    assert Presentation.check_label(:closing_costs) ==
             "Custo de fechamento (ITBI, escritura, registro) já conferido?"

    assert Presentation.check_label("closing_costs") ==
             "Custo de fechamento (ITBI, escritura, registro) já conferido?"

    assert Presentation.check_label("invalid") == "Verificação inválida"
  end

  test "displays only worksheet calculated rows and the N/A percentage" do
    rows = Presentation.analysis_rows(%ProjectLand{slope_percent: Decimal.new(30), checks: []})
    assert length(rows) == 9

    assert {"Percentual de custo de contenção/terraplenagem (sobre o custo base da obra)",
            "N/A — inviável"} in rows

    refute Enum.any?(rows, fn {label, _} ->
             label in ["Origem do percentual", "Verificações pendentes", "Resumo documental"]
           end)
  end

  describe "dashboard/2" do
    setup do
      land = %ProjectLand{
        area_m2: Decimal.new(300),
        slope_percent: Decimal.new(2),
        asking_price: Money.new(30_000_000, :BRL),
        market_reference_price: Money.new(32_000_000, :BRL),
        network_available: :yes,
        individual_registration: :yes,
        solar_orientation: :east,
        checks:
          Enum.map(
            CasaEmDia.Lands.LandCheck.keys(),
            &%CasaEmDia.Lands.LandCheck{key: &1, answer: :yes}
          )
      }

      %{land: land}
    end

    test "distinguishes saved results from valid preview and invalid inputs", %{land: land} do
      saved = Presentation.dashboard(land, true)
      assert saved.status == "Terreno seguro"
      assert saved.tone == :good
      assert saved.difference == "R$ 20.000,00"
      assert saved.documents == "0"

      assert Presentation.dashboard(Ecto.Changeset.change(land), false).status ==
               "Terreno seguro"

      invalid = land |> Ecto.Changeset.change() |> Ecto.Changeset.add_error(:area_m2, "invalid")
      assert %{valid?: false, rows: [], tone: :pending} = Presentation.dashboard(invalid, false)
    end

    test "shows incomplete, steep and documentary risk without claiming a safe status", %{
      land: land
    } do
      assert Presentation.dashboard(%{land | slope_percent: Decimal.new(5)}, false).comparison_tone ==
               :pending

      assert Presentation.dashboard(%{land | slope_percent: Decimal.new(5)}, false).status ==
               "Aguardando aba 5"

      assert Presentation.dashboard(%{land | slope_percent: Decimal.new(30)}, true).status ==
               "Terreno inviável — declividade ilegal"

      assert Presentation.dashboard(%{land | individual_registration: :no}, true).status ==
               "Risco investigável"

      expensive =
        Presentation.dashboard(%{land | asking_price: Money.new(33_000_000, :BRL)}, false)

      assert expensive.comparison_tone == :warning
      assert expensive.difference == "R$ -10.000,00"
      assert expensive.comparison == "Acima da referência de mercado"
    end
  end
end
