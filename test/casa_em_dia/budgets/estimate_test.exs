defmodule CasaEmDia.Budgets.EstimateTest do
  use ExUnit.Case, async: true
  alias CasaEmDia.Budgets.{Budget, Estimate}

  test "matches worksheet totals without rounding intermediate values" do
    result = Estimate.calculate(%Budget{}, Decimal.new(161), "SP", :normal, Money.new(80_000_000))
    assert Decimal.equal?(result.base, "50420176.8")
    assert Decimal.equal?(result.fees, "1288000")
    assert Decimal.equal?(result.foundation, "3025210.608")
    assert Decimal.equal?(result.legal, "2016807.072")
    assert Decimal.equal?(result.subtotal, "56750194.48")
    assert Decimal.equal?(result.reserve, "7661276.2548")
    assert Decimal.equal?(result.total, "64411470.7348")
    assert Estimate.money(result.total) == Money.new(64_411_471)
    assert Estimate.money(result.difference) == Money.new(15_588_529)
    assert result.sufficient?
  end

  test "preserves missing capital and distinguishes shortfall from zero" do
    result = Estimate.calculate(%Budget{}, Decimal.new(161), "SP", :normal, nil)
    assert result.difference == nil
    assert result.sufficient? == nil
    assert Estimate.money(nil) == nil
    result = Estimate.calculate(%Budget{}, Decimal.new(161), "SP", :normal, Money.new(0))
    refute result.sufficient?
    assert Decimal.negative?(result.difference)
    result = Estimate.calculate(%Budget{}, Decimal.new(0), "SP", :normal, Money.new(0))
    assert result.sufficient?
    assert Estimate.money(result.total) == Money.new(0)
  end

  test "uses regional CUB, finishing and every reserve rule from the reference table" do
    for {standard, finish, reserve} <- [
          {:low, "1", "10"},
          {:normal, "1.2", "13.5"},
          {:high, "1.75", "15"}
        ],
        {state, normal} <- [{"SP", 260_974}, {"SC", 336_602}, {"MG", 240_000}] do
      r = Estimate.calculate(%Budget{}, Decimal.new(1), state, standard, nil)
      assert r.cub == Money.new(%{low: 170_000, normal: normal, high: 350_000}[standard])
      assert Decimal.equal?(r.finish_factor, finish)
      assert Decimal.equal?(r.reserve_percent, reserve)
    end

    for {age, expected} <- [not_applicable: "17.5", up_to_20: "17.5", over_20: "22.5"] do
      r =
        Estimate.calculate(
          %Budget{work_type: :renovation, property_age: age},
          Decimal.new(100),
          "SP",
          :normal,
          nil
        )

      assert Decimal.equal?(r.reserve_percent, expected)
    end
  end
end
