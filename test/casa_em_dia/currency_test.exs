defmodule CasaEmDia.CurrencyTest do
  use ExUnit.Case, async: true
  alias CasaEmDia.Currency

  describe "parse/1" do
    test "accepts reais with exact cents and Brazilian grouping" do
      for value <- [
            "320000.12",
            "320000,12",
            "320.000,12",
            " R$ 320.000,12 ",
            Decimal.new("320000.12")
          ] do
        assert Currency.parse(value) == {:ok, Money.new(32_000_012, :BRL)}
      end

      assert Currency.parse("320.000") == {:ok, Money.new(32_000_000, :BRL)}
      assert Currency.parse(320_000) == {:ok, Money.new(32_000_000, :BRL)}
      assert Currency.parse(Money.new(123, :BRL)) == {:ok, Money.new(123, :BRL)}
      assert Currency.parse("0,01") == {:ok, Money.new(1, :BRL)}
      assert Currency.parse("-1,50") == {:ok, Money.new(-150, :BRL)}
      for value <- [nil, "", "  "], do: assert(Currency.parse(value) == {:ok, nil})
    end

    test "rejects fractions of cents, malformed text, floats and foreign currencies" do
      for value <- [
            "1,001",
            "1.00001",
            "12.34,56",
            "abc123",
            "123abc",
            "1e3",
            "1,2,3",
            "1,234.56",
            Decimal.new("1.001"),
            1.2,
            Money.new(100, :USD),
            %{},
            []
          ] do
        assert Currency.parse(value) == :error
      end
    end
  end

  describe "input_value/1" do
    test "formats values, leaves blanks and preserves invalid text" do
      assert Currency.input_value(Money.new(32_000_012, :BRL)) == "320.000,12"
      assert Currency.input_value("320000") == "320.000,00"
      assert Currency.input_value(nil) == ""
      assert Currency.input_value("invalid") == "invalid"
      assert Currency.input_value(%{}) == ""
    end
  end

  describe "cast_fields/2" do
    test "keeps raw params and casts only supplied currency fields" do
      types = %{price: Money.Ecto.Amount.Type, untouched: Money.Ecto.Amount.Type}
      original = Money.new(500, :BRL)
      cs = Ecto.Changeset.cast({%{price: original}, types}, %{"price" => "1.234,56"}, [])
      cs = Currency.cast_fields(cs, [:price, :untouched])
      assert cs.changes.price == Money.new(123_456, :BRL)
      assert cs.params["price"] == "1.234,56"
      refute Map.has_key?(cs.changes, :untouched)

      invalid =
        {%{}, types}
        |> Ecto.Changeset.cast(%{price: "garbage"}, [])
        |> Currency.cast_fields([:price])

      refute invalid.valid?
      assert Keyword.has_key?(invalid.errors, :price)
    end
  end
end
