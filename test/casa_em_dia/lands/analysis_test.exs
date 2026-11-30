defmodule CasaEmDia.Lands.AnalysisTest do
  use ExUnit.Case, async: true
  alias CasaEmDia.Lands.Analysis
  alias CasaEmDia.Lands.LandCheck
  alias CasaEmDia.Lands.ProjectLand
  alias Decimal, as: D

  defp land(attrs \\ %{}) do
    struct!(
      ProjectLand,
      Map.merge(
        %{
          asking_price: D.new(300_000),
          market_reference_price: D.new(320_000),
          slope_percent: D.new(2),
          construction_base_estimate: D.new(500_000),
          infrastructure_estimate: D.new(0),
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
      assert D.equal?(result.containment, 0)
      assert D.equal?(result.total, 300_000)
      assert D.equal?(result.difference, 20_000)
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
        assert D.equal?(result.containment, 5000 * rate)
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
        assert D.equal?(result.containment, 5000 * rate)
      end
    end

    test "preserves unknown costs and avoids division by zero" do
      for field <- [:asking_price, :construction_base_estimate, :infrastructure_estimate] do
        assert Analysis.calculate(land(%{field => nil})).total == nil
      end

      for attrs <- [
            %{asking_price: nil},
            %{market_reference_price: nil},
            %{market_reference_price: D.new(0)}
          ] do
        assert Analysis.calculate(land(attrs)).discount == nil
      end

      assert Analysis.calculate(land(%{market_reference_price: nil})).difference == nil
    end

    test "rounds money half up and preserves a negative comparison" do
      result =
        Analysis.calculate(
          land(%{
            construction_base_estimate: D.new("100.10"),
            containment_rate: D.new(5),
            asking_price: D.new(330_000)
          })
        )

      assert D.equal?(result.containment, "5.01")
      assert D.equal?(result.total, "330005.01")
      assert D.equal?(result.difference, "-10005.01")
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
