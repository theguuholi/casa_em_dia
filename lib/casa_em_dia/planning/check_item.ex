defmodule CasaEmDia.Planning.CheckItem do
  @moduledoc "A typed task embedded in a stage. Checking it reports task completion, not verified construction or a payment."
  use Ecto.Schema
  import Ecto.Changeset
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  embedded_schema do
    field :label, :string
    field :checked, :boolean, default: false
  end

  @typedoc "Stable UUID, nil before insertion."
  @type id :: Ecto.UUID.t() | nil
  @typedoc "Task description."
  @type label :: String.t() | nil
  @typedoc "Owner-reported completion, never physical progress."
  @type checked :: boolean()
  @typedoc "Validated checkitem data."
  @type t :: %__MODULE__{
          id: id(),
          label: label(),
          checked: checked()
        }

  @doc "Validates a named task; it starts unchecked unless explicitly reported."
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(item, attrs) do
    item
    |> cast(attrs, [:id, :label, :checked])
    |> update_change(:label, &String.trim/1)
    |> validate_required([:label, :checked])
    |> validate_length(:label, max: 200)
  end
end
