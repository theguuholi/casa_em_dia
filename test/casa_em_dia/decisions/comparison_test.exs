defmodule CasaEmDia.Decisions.ComparisonTest do
  use ExUnit.Case, async: true
  alias CasaEmDia.Decisions.{Comparison, Decision}
  alias CasaEmDia.Projects.Project

  test "uses worksheet factors, separates waiting and never invents construction estimates" do
    decision = %Decision{
      has_property: true,
      ready_price: Money.new(180_000_000),
      monthly_rent: Money.new(430_000)
    }

    project = %Project{construction_standard: :normal, target_months: 12}
    result = Comparison.calculate(decision, %{area: Decimal.new(170)}, project)
    assert result.renovation == Money.new(68_510_000)
    assert result.purchase == Money.new(187_200_000)
    assert result.waiting == Money.new(5_160_000)
    assert result.construction == nil
    assert result.recommendation == nil
  end

  test "preserves unavailable values and computes every standard with decimal precision" do
    for {standard, cents} <- [low: 22_750_000, normal: 40_300_000, high: 100_750_000] do
      result =
        Comparison.calculate(%Decision{has_property: true}, %{area: Decimal.new(100)}, %Project{
          construction_standard: standard,
          target_months: 12
        })

      assert result.renovation == Money.new(cents)
      assert result.purchase == nil
      assert result.waiting == nil
    end

    for own <- [nil, false] do
      assert Comparison.calculate(
               %Decision{has_property: own},
               %{area: Decimal.new(100)},
               %Project{construction_standard: :normal}
             ).renovation == nil
    end

    result =
      Comparison.calculate(
        %Decision{has_property: true, ready_price: Money.new(0), monthly_rent: Money.new(0)},
        %{area: Decimal.new(0)},
        %Project{construction_standard: :normal, target_months: 12}
      )

    assert result.renovation == Money.new(0)
    assert result.purchase == Money.new(0)
    assert result.waiting == Money.new(0)
  end
end
