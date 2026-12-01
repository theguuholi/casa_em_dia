defmodule CasaEmDia.Lands.AnalysisTest do
  use ExUnit.Case, async: true

  alias CasaEmDia.Lands.Analysis
  alias CasaEmDia.Lands.LandCheck
  alias CasaEmDia.Lands.ProjectLand

  setup do
    land = %ProjectLand{
      asking_price: Money.new(30_000_000, :BRL),
      market_reference_price: Money.new(32_000_000, :BRL),
      slope_percent: Decimal.new(2),
      network_available: :yes,
      solar_orientation: :east,
      individual_registration: :yes,
      checks: [
        %LandCheck{key: :subdivision_approval, answer: :yes},
        %LandCheck{key: :urban_parameters, answer: :yes},
        %LandCheck{key: :environmental_restrictions, answer: :yes},
        %LandCheck{key: :seller_records, answer: :yes},
        %LandCheck{key: :closing_costs, answer: :yes},
        %LandCheck{key: :condominium_rules, answer: :yes}
      ]
    }

    %{land: land}
  end

  describe "discount" do
    test "calculates the market discount with one decimal place", %{land: land} do
      result = Analysis.calculate(land)

      assert Decimal.equal?(result.discount, "6.3")
    end

    test "leaves the discount blank when the reference is zero", %{land: land} do
      land = %{land | market_reference_price: Money.new(0, :BRL)}

      result = Analysis.calculate(land)

      assert result.discount == nil
    end

    test "treats a blank asking price as zero", %{land: land} do
      result = Analysis.calculate(%{land | asking_price: nil})

      assert Decimal.equal?(result.discount, 100)
    end
  end

  describe "containment" do
    test "does not require a construction base when the rate is zero", %{land: land} do
      result = Analysis.calculate(land)

      assert result.rate == Decimal.new(0)
      assert result.containment == Money.new(0, :BRL)
      assert result.slope == "Baixo"
    end

    test "waits for the external construction base when the rate is positive", %{land: land} do
      land = %{land | slope_percent: Decimal.new(5)}

      result = Analysis.calculate(land)

      assert result.containment == nil
      assert result.total == nil
      assert result.difference == nil
      assert result.verdict == "Aguardando custo base da construção"
    end

    test "rounds the containment cost to cents", %{land: land} do
      land = %{land | slope_percent: Decimal.new(5)}
      construction_base = Money.new(10_010, :BRL)

      result = Analysis.calculate(land, construction_base)

      assert result.containment == Money.new(501, :BRL)
    end
  end

  describe "slope boundaries" do
    test "uses 0% containment at 0% slope", %{land: land} do
      land = %{land | slope_percent: Decimal.new("0")}
      construction_base = Money.new(50_000_000, :BRL)

      result = Analysis.calculate(land, construction_base)

      assert result.rate == Decimal.new(0)
      assert result.containment == Money.new(0, :BRL)
      assert result.total == Money.new(30_000_000, :BRL)
      assert result.slope == "Baixo"
    end

    test "uses 0% containment at 4.9999% slope", %{land: land} do
      land = %{land | slope_percent: Decimal.new("4.9999")}
      construction_base = Money.new(50_000_000, :BRL)

      result = Analysis.calculate(land, construction_base)

      assert result.rate == Decimal.new(0)
      assert result.containment == Money.new(0, :BRL)
      assert result.total == Money.new(30_000_000, :BRL)
      assert result.slope == "Baixo"
    end

    test "uses 5% containment at 5% slope", %{land: land} do
      land = %{land | slope_percent: Decimal.new("5")}
      construction_base = Money.new(50_000_000, :BRL)

      result = Analysis.calculate(land, construction_base)

      assert result.rate == Decimal.new(5)
      assert result.containment == Money.new(2_500_000, :BRL)
      assert result.total == Money.new(32_500_000, :BRL)
      assert result.slope == "Médio — contenção simples"
    end

    test "uses 5% containment at 14.9999% slope", %{land: land} do
      land = %{land | slope_percent: Decimal.new("14.9999")}
      construction_base = Money.new(50_000_000, :BRL)

      result = Analysis.calculate(land, construction_base)

      assert result.rate == Decimal.new(5)
      assert result.containment == Money.new(2_500_000, :BRL)
      assert result.total == Money.new(32_500_000, :BRL)
      assert result.slope == "Médio — contenção simples"
    end

    test "uses 15% containment at 15% slope", %{land: land} do
      land = %{land | slope_percent: Decimal.new("15")}
      construction_base = Money.new(50_000_000, :BRL)

      result = Analysis.calculate(land, construction_base)

      assert result.rate == Decimal.new(15)
      assert result.containment == Money.new(7_500_000, :BRL)
      assert result.total == Money.new(37_500_000, :BRL)
      assert result.slope == "Alto — exige contenção robusta"
    end

    test "uses 15% containment at 29.9999% slope", %{land: land} do
      land = %{land | slope_percent: Decimal.new("29.9999")}
      construction_base = Money.new(50_000_000, :BRL)

      result = Analysis.calculate(land, construction_base)

      assert result.rate == Decimal.new(15)
      assert result.containment == Money.new(7_500_000, :BRL)
      assert result.total == Money.new(37_500_000, :BRL)
      assert result.slope == "Alto — exige contenção robusta"
    end

    test "uses N/A containment at 30% slope", %{land: land} do
      land = %{land | slope_percent: Decimal.new("30")}
      construction_base = Money.new(50_000_000, :BRL)

      result = Analysis.calculate(land, construction_base)

      assert result.rate == nil
      assert result.containment == Money.new(0, :BRL)
      assert result.total == Money.new(30_000_000, :BRL)
      assert result.slope == "Muito alta — declividade de 30% ou mais"
    end

    test "uses N/A containment at 31% slope", %{land: land} do
      land = %{land | slope_percent: Decimal.new("31")}
      construction_base = Money.new(50_000_000, :BRL)

      result = Analysis.calculate(land, construction_base)

      assert result.rate == nil
      assert result.containment == Money.new(0, :BRL)
      assert result.total == Money.new(30_000_000, :BRL)
      assert result.slope == "Muito alta — declividade de 30% ou mais"
    end
  end

  describe "solar orientation" do
    test "classifies north orientation", %{land: land} do
      result = Analysis.calculate(%{land | solar_orientation: :north})

      assert result.solar == "Favorável — boa captação solar de inverno"
    end

    test "classifies west orientation", %{land: land} do
      result = Analysis.calculate(%{land | solar_orientation: :west})

      assert result.solar ==
               "Risco alto — fachada oeste exige proteção solar (brise/vidro especial)"
    end

    test "classifies east orientation", %{land: land} do
      result = Analysis.calculate(%{land | solar_orientation: :east})

      assert result.solar == "Neutro"
    end

    test "classifies south orientation", %{land: land} do
      result = Analysis.calculate(%{land | solar_orientation: :south})

      assert result.solar == "Neutro"
    end

    test "classifies unknown orientation", %{land: land} do
      result = Analysis.calculate(%{land | solar_orientation: :unknown})

      assert result.solar == "Neutro"
    end
  end

  describe "infrastructure" do
    test "adds the solution cost when the network is unavailable", %{land: land} do
      land = %{land | network_available: :no, infrastructure_estimate: Money.new(1_000_000, :BRL)}

      result = Analysis.calculate(land)

      assert result.total == Money.new(31_000_000, :BRL)
    end

    test "ignores the solution cost when the network is available", %{land: land} do
      land = %{
        land
        | network_available: :yes,
          infrastructure_estimate: Money.new(1_000_000, :BRL)
      }

      result = Analysis.calculate(land)

      assert result.total == Money.new(30_000_000, :BRL)
    end

    test "does not add the solution cost for a blank network answer", %{land: land} do
      land = %{
        land
        | network_available: :unknown,
          infrastructure_estimate: Money.new(1_000_000, :BRL)
      }

      result = Analysis.calculate(land)

      assert result.total == Money.new(30_000_000, :BRL)
    end

    test "treats a blank solution cost as zero", %{land: land} do
      result = Analysis.calculate(%{land | network_available: :no})

      assert result.total == Money.new(30_000_000, :BRL)
    end
  end

  describe "verdict" do
    test "calculates the diagnosis for a flat serviced lot below market price", %{land: land} do
      result = Analysis.calculate(land)

      assert result.negative == 0
      assert result.total == Money.new(30_000_000, :BRL)
      assert result.difference == Money.new(2_000_000, :BRL)
      assert result.verdict == "Terreno seguro"
    end

    test "prioritizes steep slope over missing registration", %{land: land} do
      land = %{land | slope_percent: Decimal.new(30), individual_registration: :no}

      result = Analysis.calculate(land)

      assert result.verdict == "Terreno inviável — declividade elevada"
    end

    test "prioritizes missing registration over a negative checklist answer", %{land: land} do
      land = %{land | individual_registration: :no, checks: [%LandCheck{answer: :no}]}

      result = Analysis.calculate(land)

      assert result.verdict == "Terreno com risco investigável — sem matrícula individualizada"
    end

    test "prioritizes a negative checklist answer over financial risk", %{land: land} do
      land = %{
        land
        | asking_price: Money.new(33_000_000, :BRL),
          checks: [%LandCheck{answer: :no}]
      }

      result = Analysis.calculate(land)

      assert result.negative == 1
      assert result.verdict == "Terreno com risco investigável — pendência no checklist jurídico"
    end

    test "reports financial risk and preserves the negative difference", %{land: land} do
      land = %{land | asking_price: Money.new(33_000_000, :BRL)}

      result = Analysis.calculate(land)

      assert result.difference == Money.new(-1_000_000, :BRL)

      assert result.verdict ==
               "Terreno com risco investigável — custo real supera o valor de mercado"
    end

    test "accepts a cost equal to the market reference", %{land: land} do
      result = Analysis.calculate(%{land | asking_price: Money.new(32_000_000, :BRL)})

      assert result.verdict == "Terreno seguro"
    end

    test "does not count a blank answer as No", %{land: land} do
      result = Analysis.calculate(%{land | checks: [%LandCheck{answer: :pending}]})

      assert result.negative == 0
    end

    test "treats missing optional amounts and slope as zero" do
      result = Analysis.calculate(%ProjectLand{checks: []})

      assert result.total == Money.new(0, :BRL)
      assert result.difference == Money.new(0, :BRL)
      assert result.discount == nil
      assert result.slope == "Baixo"
      assert result.verdict == "Terreno seguro"
    end
  end
end
