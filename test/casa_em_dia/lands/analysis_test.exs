defmodule CasaEmDia.Lands.AnalysisTest do
  use ExUnit.Case, async: true
  alias CasaEmDia.Lands.{Analysis, LandCheck, ProjectLand}
  alias Decimal, as: D

  defp money(reais), do: Money.parse!(D.new(reais), :BRL)

  defp land(attrs \\ %{}) do
    struct!(
      ProjectLand,
      Map.merge(
        %{
          asking_price: money("300000"),
          market_reference_price: money("320000"),
          slope_percent: D.new(2),
          network_available: :yes,
          solar_orientation: :east,
          individual_registration: :yes,
          checks: Enum.map(LandCheck.keys(), &%LandCheck{key: &1, answer: :yes})
        },
        attrs
      )
    )
  end

  describe "calculate/2 — worksheet 3 formula parity" do
    test "B7 and B23:B33 reproduce the supplied worksheet example" do
      result = Analysis.calculate(land(), money("504201.77"))
      assert D.equal?(result.discount, "6.3")
      assert result.negative == 0
      assert result.slope == "Baixo"
      assert D.equal?(result.rate, 0)
      assert result.containment == money("0")
      assert result.solar == "Neutro"
      assert result.total == money("300000")
      assert result.difference == money("20000")
      assert result.verdict == "Terreno seguro"
    end

    test "B26:B28 preserve every boundary, including N/A producing zero containment" do
      for {slope, rate, cost, label} <- [
            {"0", 0, "0", "Baixo"},
            {"4.9999", 0, "0", "Baixo"},
            {"5", 5, "25000", "Médio — contenção simples"},
            {"14.9999", 5, "25000", "Médio — contenção simples"},
            {"15", 15, "75000", "Alto — exige contenção robusta"},
            {"29.9999", 15, "75000", "Alto — exige contenção robusta"},
            {"30", nil, "0", "ILEGAL — acima do limite legal (30%)"},
            {"31", nil, "0", "ILEGAL — acima do limite legal (30%)"}
          ] do
        result = Analysis.calculate(land(%{slope_percent: D.new(slope)}), money("500000"))
        assert result.rate == if(rate, do: D.new(rate))
        assert result.slope == label
        assert result.containment == money(cost)
        assert result.total == Money.add(money("300000"), money(cost))
      end
    end

    test "B28 obtains its base only from the external argument and rounds BRL cents" do
      assert Analysis.calculate(land(%{slope_percent: D.new(5)}), money("100.10")).containment ==
               money("5.01")

      result = Analysis.calculate(land(%{slope_percent: D.new(5)}))
      assert result.containment == nil
      assert result.total == nil
      assert result.difference == nil
      assert result.verdict == "Aguardando custo base da obra (aba 5)"
      assert Analysis.calculate(land()).containment == money("0")
      assert Analysis.calculate(land(%{slope_percent: D.new(30)})).containment == money("0")
    end

    test "B30 only adds B14 when the combined network answer is No" do
      for network <- [:yes, :unknown] do
        assert Analysis.calculate(
                 land(%{network_available: network, infrastructure_estimate: money("10000")})
               ).total == money("300000")
      end

      assert Analysis.calculate(
               land(%{network_available: :no, infrastructure_estimate: money("10000")})
             ).total == money("310000")

      assert Analysis.calculate(land(%{network_available: :no})).total == money("300000")
    end

    test "blank local cells follow spreadsheet arithmetic and B7 guards zero reference" do
      result = Analysis.calculate(%ProjectLand{checks: []})
      assert result.total == money("0")
      assert result.difference == money("0")
      assert result.discount == nil
      assert result.slope == "Baixo"
      assert result.solar == "Neutro"
      assert result.verdict == "Terreno seguro"
      assert Analysis.calculate(land(%{market_reference_price: money("0")})).discount == nil
      assert D.equal?(Analysis.calculate(land(%{asking_price: nil})).discount, 100)
    end

    test "B29 applies the exact four orientation choices" do
      assert Analysis.calculate(land(%{solar_orientation: :north})).solar ==
               "Favorável — boa captação solar de inverno"

      assert Analysis.calculate(land(%{solar_orientation: :west})).solar ==
               "Risco alto — fachada oeste exige proteção solar (brise/vidro especial)"

      for direction <- [:east, :south, :unknown],
          do: assert(Analysis.calculate(land(%{solar_orientation: direction})).solar == "Neutro")
    end

    test "B23 and B33 keep the original precedence and negative comparison" do
      no_checks = Enum.map(LandCheck.keys(), &%LandCheck{key: &1, answer: :no})

      risk =
        land(%{checks: no_checks, individual_registration: :no, asking_price: money("330000")})

      assert Analysis.calculate(%{risk | slope_percent: D.new(30)}).verdict ==
               "Terreno inviável — declividade ilegal"

      assert Analysis.calculate(risk).verdict ==
               "Terreno com risco investigável — sem matrícula individualizada"

      assert Analysis.calculate(%{risk | individual_registration: :yes}).verdict ==
               "Terreno com risco investigável — pendência no checklist jurídico"

      assert Analysis.calculate(risk).negative == 6
      expensive = Analysis.calculate(land(%{asking_price: money("330000")}))
      assert expensive.difference == money("-10000")

      assert expensive.verdict ==
               "Terreno com risco investigável — custo real supera o valor de mercado"

      assert Analysis.calculate(land(%{asking_price: money("320000")})).verdict ==
               "Terreno seguro"

      assert Analysis.calculate(land(%{checks: [%LandCheck{answer: :pending}]})).negative == 0
    end
  end
end
