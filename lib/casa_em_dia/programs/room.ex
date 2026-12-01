defmodule CasaEmDia.Programs.Room do
  @moduledoc """
  One independently measured room in a project's program. Rooms are embedded in
  JSONB, have stable UUIDs and accept custom names. Blank area and zero do not add
  area; weekly use is optional and limited to integer days from zero to seven.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  embedded_schema do
    field :name, :string
    field :priority, Ecto.Enum, values: [:need, :wish], default: :need
    field :frequency, :integer
    field :area, :decimal
  end

  @typedoc "Stable embedded UUID, or nil before creation."
  @type id :: Ecto.UUID.t() | nil
  @typedoc "User-defined room name, required and at most 80 characters."
  @type name :: String.t() | nil
  @typedoc "Whether this room is a necessity or a wish."
  @type priority :: :need | :wish
  @typedoc "Days used per week, nil if undecided."
  @type frequency :: 0..7 | nil
  @typedoc "Non-negative useful area in square metres, nil if undecided."
  @type area :: Decimal.t() | nil
  @typedoc "Room draft or persisted embedded room."
  @type t :: %__MODULE__{
          id: id(),
          name: name(),
          priority: priority(),
          frequency: frequency(),
          area: area()
        }

  @doc "Validates a room, accepting decimal comma or point for its optional area."
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(room, attrs) do
    attrs = Map.new(attrs, fn {key, value} -> {to_string(key), value} end)

    attrs =
      if Map.has_key?(attrs, "area"),
        do: Map.update!(attrs, "area", &normalize_area/1),
        else: attrs

    room
    |> cast(attrs, [:id, :name, :priority, :frequency, :area],
      message: fn _field, _meta -> "valor inválido" end
    )
    |> update_change(:name, &String.trim/1)
    |> validate_required([:name, :priority], message: "preencha este campo")
    |> validate_length(:name, max: 80, message: "use até 80 caracteres")
    |> validate_number(:frequency,
      greater_than_or_equal_to: 0,
      less_than_or_equal_to: 7,
      message: "informe de 0 a 7 dias"
    )
    |> validate_number(:area,
      greater_than_or_equal_to: 0,
      message: "informe uma área igual ou maior que zero"
    )
  end

  defp normalize_area(value) when is_binary(value),
    do: value |> String.trim() |> String.replace(",", ".")

  defp normalize_area(value), do: value
end
