defmodule CasaEmDia.Currency do
  @moduledoc "BRL input boundary: accepts exact reais, casts Money values and formats reusable currency inputs without floats."
  import Ecto.Changeset

  @doc "Parses BRL Money, exact numeric reais or Brazilian/canonical decimal text; rejects malformed values, foreign currencies and fractions of a cent."
  @spec parse(term()) :: {:ok, Money.t() | nil} | :error
  def parse(nil), do: {:ok, nil}

  def parse(%Money{currency: :BRL, amount: amount} = value) when is_integer(amount),
    do: {:ok, value}

  def parse(value) when is_integer(value), do: parse(Decimal.new(value))

  def parse(%Decimal{} = value) do
    if Decimal.equal?(value, Decimal.round(value, 2)),
      do: Money.parse(value, :BRL),
      else: :error
  end

  def parse(value) when is_binary(value) do
    value = value |> String.trim() |> String.replace_prefix("R$", "") |> String.trim()

    cond do
      value == "" ->
        {:ok, nil}

      Regex.match?(~r/^-?(?:\d{1,3}(?:\.\d{3})+|\d+)(?:,\d{1,2})?$/, value) ->
        value |> String.replace(".", "") |> String.replace(",", ".") |> Decimal.new() |> parse()

      Regex.match?(~r/^-?\d+\.\d{1,2}$/, value) ->
        value |> Decimal.new() |> parse()

      true ->
        :error
    end
  end

  def parse(_value), do: :error

  @doc "Casts selected currency params in reais while retaining raw form params for validation feedback."
  @spec cast_fields(Ecto.Changeset.t(), [atom()]) :: Ecto.Changeset.t()
  def cast_fields(changeset, fields) do
    Enum.reduce(fields, changeset, fn field, acc ->
      case Map.fetch(acc.params, Atom.to_string(field)) do
        {:ok, value} -> cast_field(acc, field, value)
        :error -> acc
      end
    end)
  end

  @doc "Formats valid input without a currency symbol and preserves invalid text for correction."
  @spec input_value(term()) :: String.t()
  def input_value(value) do
    case parse(value) do
      {:ok, nil} -> ""
      {:ok, money} -> Money.to_string(money, symbol: false)
      :error when is_binary(value) -> value
      :error -> ""
    end
  end

  defp cast_field(changeset, field, value) do
    case parse(value) do
      {:ok, money} ->
        put_change(changeset, field, money)

      :error ->
        add_error(changeset, field, "informe um valor em reais com até duas casas decimais")
    end
  end
end
