defmodule CasaEmDia.Lands.AnalysisTest do
  use ExUnit.Case, async: true
  alias CasaEmDia.Lands.Analysis
  alias CasaEmDia.Lands.LandCheck
  alias CasaEmDia.Lands.ProjectLand
  alias Decimal, as: D

  defp money(reais), do: reais |> D.new() |> Money.parse!(:BRL)

  defp land(attrs \\ %{}) do
    struct!(
      ProjectLand,
      Map.merge(
        %{
          asking_price: money(300_000),
          market_reference_price: money(320_000),
          slope_percent: D.new(2),
          construction_base_estimate: money(500_000),
          infrastructure_estimate: money(0),
          water_availability: :available,
          sewage_availability: :available,
          solar_orientation: :east,
          individual_registration: :yes,
          checks: Enum.map(LandCheck.keys(), &%LandCheck{key: &1, answer: :yes})
        },
        attrs
      )
    )
  end

  describe "calculate/1" do
    test "reproduces the example with explicit zero infrastructure and no documentary alerts" do
      result = Analysis.calculate(land())
      assert D.equal?(result.discount, "6.3")
      assert D.equal?(result.rate, 0)
      assert Money.equals?(result.containment, money(0))
      assert Money.equals?(result.total, money(300_000))
      assert Money.equals?(result.difference, money(20_000))
      assert result.negative == 0
      assert result.pending == 0

      assert result.summary ==
               "Sem alertas nas respostas registradas. Isso não certifica a segurança do terreno."
    end

    test "uses illustrative slope boundaries and accepts explicit rates including zero" do
      for {slope, rate} <- [
            {"0", 0},
            {"4.9999", 0},
            {"5", 5},
            {"14.9999", 5},
            {"15", 15},
            {"29.9999", 15}
          ] do
        result = Analysis.calculate(land(%{slope_percent: D.new(slope)}))
        assert D.equal?(result.rate, rate)
        assert Money.equals?(result.containment, money(5000 * rate))
        assert result.rate_source == :reference
      end

      for slope <- [nil, D.new(30), D.new(1000)] do
        result = Analysis.calculate(land(%{slope_percent: slope}))
        assert result.rate == nil
        assert result.total == nil
      end

      for rate <- [0, 7, 100] do
        result = Analysis.calculate(land(%{slope_percent: nil, containment_rate: D.new(rate)}))
        assert D.equal?(result.rate, rate)
        assert result.rate_source == :informed
        assert Money.equals?(result.containment, money(5000 * rate))
      end
    end

    test "preserves unknown costs and avoids division by zero" do
      assert Analysis.calculate(land(%{asking_price: nil})).total == nil

      assert Analysis.calculate(land(%{construction_base_estimate: nil, slope_percent: D.new(5)})).total ==
               nil

      assert Analysis.calculate(
               land(%{infrastructure_estimate: nil, water_availability: :unavailable})
             ).total == nil

      for attrs <- [
            %{asking_price: nil},
            %{market_reference_price: nil},
            %{market_reference_price: money(0)}
          ] do
        assert Analysis.calculate(land(attrs)).discount == nil
      end

      assert Analysis.calculate(land(%{market_reference_price: nil})).difference == nil
    end

    test "classifies slope and solar orientation using the source model" do
      for {slope, alert} <- [
            {"0", "Baixo"},
            {"4.9999", "Baixo"},
            {"5", "Médio — contenção simples"},
            {"14.9999", "Médio — contenção simples"},
            {"15", "Alto — exige contenção robusta"},
            {"29.9999", "Alto — exige contenção robusta"},
            {"30", "Fora do limite do modelo — declividade a partir de 30%"}
          ] do
        assert Analysis.calculate(land(%{slope_percent: D.new(slope)})).slope == alert
      end

      assert Analysis.calculate(land(%{slope_percent: nil})).slope == "Não informada"

      assert Analysis.calculate(land(%{solar_orientation: :west})).solar ==
               "Risco alto — fachada oeste exige proteção solar (brise/vidro especial)"

      assert Analysis.calculate(land(%{solar_orientation: :north})).solar ==
               "Favorável — boa captação solar de inverno"

      for orientation <- [:east, :south, :northeast, :southeast, :southwest, :northwest] do
        assert Analysis.calculate(land(%{solar_orientation: orientation})).solar == "Neutro"
      end

      assert Analysis.calculate(land(%{solar_orientation: :unknown})).solar ==
               "Aguardando informação"
    end

    test "adds infrastructure only when a network is absent and handles zero containment without a base" do
      for cost <- [nil, money(10_000)] do
        result =
          Analysis.calculate(
            land(%{infrastructure_estimate: cost, construction_base_estimate: nil})
          )

        assert Money.equals?(result.infrastructure, money(0))
        assert Money.equals?(result.containment, money(0))
        assert Money.equals?(result.total, money(300_000))
      end

      for {water, sewage} <- [
            {:unavailable, :available},
            {:available, :unavailable},
            {:unavailable, :unavailable}
          ] do
        result =
          Analysis.calculate(
            land(%{
              water_availability: water,
              sewage_availability: sewage,
              infrastructure_estimate: money(10_000)
            })
          )

        assert Money.equals?(result.infrastructure, money(10_000))
        assert Money.equals?(result.total, money(310_000))
      end

      assert Analysis.calculate(land(%{water_availability: :unknown})).total == nil

      assert Analysis.calculate(
               land(%{water_availability: :unavailable, infrastructure_estimate: nil})
             ).total == nil
    end

    test "applies verdict precedence and includes financial risk" do
      assert Analysis.calculate(land()).verdict == "Terreno seguro — classificação da planilha"

      assert Analysis.calculate(land(%{asking_price: money(320_000)})).verdict ==
               "Terreno seguro — classificação da planilha"

      assert Analysis.calculate(land(%{asking_price: money(320_001)})).verdict ==
               "Terreno com risco investigável — custo de implantação supera o valor de mercado"

      no_checks = Enum.map(LandCheck.keys(), &%LandCheck{key: &1, answer: :no})

      assert Analysis.calculate(land(%{checks: no_checks, asking_price: money(330_000)})).verdict ==
               "Terreno com risco investigável — pendência no checklist jurídico"

      assert Analysis.calculate(land(%{individual_registration: :no, checks: no_checks})).verdict ==
               "Terreno com risco investigável — sem matrícula individualizada"

      assert Analysis.calculate(
               land(%{
                 slope_percent: D.new(30),
                 individual_registration: :no,
                 containment_rate: D.new(0)
               })
             ).verdict == "Terreno inviável — declividade a partir de 30% (regra da planilha)"
    end

    test "never issues a favorable verdict for incomplete inputs" do
      for attrs <- [
            %{checks: [%LandCheck{answer: :pending}]},
            %{checks: []},
            %{individual_registration: :unknown},
            %{slope_percent: nil, containment_rate: D.new(0)},
            %{solar_orientation: :unknown},
            %{market_reference_price: nil},
            %{asking_price: nil}
          ] do
        assert Analysis.calculate(land(attrs)).verdict ==
                 "Diagnóstico incompleto — preencha as informações pendentes"
      end
    end

    test "rounds money half up and preserves a negative comparison" do
      result =
        Analysis.calculate(
          land(%{
            construction_base_estimate: money("100.10"),
            containment_rate: D.new(5),
            asking_price: money(330_000)
          })
        )

      assert Money.equals?(result.containment, money("5.01"))
      assert Money.equals?(result.total, money("330005.01"))
      assert Money.equals?(result.difference, money("-10005.01"))
      assert D.equal?(result.discount, "-3.1")
    end

    test "distinguishes negative, pending, not-applicable and registration concerns" do
      result =
        Analysis.calculate(
          land(%{
            checks: [
              %LandCheck{answer: :no},
              %LandCheck{answer: :pending},
              %LandCheck{answer: :not_applicable}
            ]
          })
        )

      assert result.negative == 1
      assert result.pending == 1
      assert result.summary == "1 verificações precisam de atenção."

      assert Analysis.calculate(land(%{checks: [%LandCheck{answer: :pending}]})).summary ==
               "Verificações pendentes; complete as informações."

      assert Analysis.calculate(land(%{individual_registration: :unknown})).summary ==
               "Verificações pendentes; complete as informações."

      assert Analysis.calculate(land(%{individual_registration: :no})).summary =~
               "Matrícula individualizada"
    end
  end
end
