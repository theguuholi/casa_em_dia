defmodule CasaEmDia.Lands.PresentationTest do
  use ExUnit.Case, async: true
  alias CasaEmDia.Lands.Presentation
  alias CasaEmDia.Lands.ProjectLand

  test "formats decimal values and missing information" do
    assert Presentation.number(nil) == "Aguardando informação"
    assert Presentation.number(Decimal.new("6.3")) == "6,3"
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

  test "displays the diagnosis details and the inapplicable containment rate" do
    rows = Presentation.dashboard(%ProjectLand{slope_percent: Decimal.new(30), checks: []}).rows
    assert length(rows) == 9

    assert {"Percentual de custo de contenção/terraplenagem (sobre o custo base da obra)",
            "N/A — inviável"} in rows

    refute Enum.any?(rows, fn {label, _} ->
             label in ["Origem do percentual", "Verificações pendentes", "Resumo documental"]
           end)
  end

  describe "dashboard/1" do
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

    test "formats valid data and pauses the preview for invalid inputs", %{land: land} do
      saved = Presentation.dashboard(land)
      assert saved.status == "Terreno seguro"
      assert saved.tone == :good
      assert saved.difference == Money.new(2_000_000)
      assert saved.documents == "0"

      assert Presentation.dashboard(Ecto.Changeset.change(land)).status ==
               "Terreno seguro"

      invalid = land |> Ecto.Changeset.change() |> Ecto.Changeset.add_error(:area_m2, "invalid")
      assert %{valid?: false, rows: [], tone: :pending} = Presentation.dashboard(invalid)
    end

    test "shows incomplete, steep and documentary risk without claiming a safe status", %{
      land: land
    } do
      assert Presentation.dashboard(%{land | slope_percent: Decimal.new(5)}).comparison_tone ==
               :pending

      assert Presentation.dashboard(%{land | slope_percent: Decimal.new(5)}).status ==
               "Aguardando custo base"

      assert Presentation.dashboard(%{land | slope_percent: Decimal.new(30)}).status ==
               "Terreno inviável — declividade elevada"

      assert Presentation.dashboard(%{land | individual_registration: :no}).status ==
               "Risco investigável"

      expensive =
        Presentation.dashboard(%{land | asking_price: Money.new(33_000_000, :BRL)})

      assert expensive.comparison_tone == :warning
      assert expensive.difference == Money.new(-1_000_000)
      assert expensive.comparison == "Acima da referência de mercado"
    end
  end
end
