defmodule CasaEmDia.Geography.State do
  @moduledoc "Read-only Brazilian federative units imported from IBGE; IDs are official codes."
  use Ecto.Schema

  @primary_key {:id, :integer, autogenerate: false}
  schema "states" do
    field :name, :string
    field :abbreviation, :string
    has_many :cities, CasaEmDia.Geography.City
  end

  @typedoc "Official IBGE code, unset before import."
  @type id :: pos_integer() | nil

  @typedoc "Official federative-unit name."
  @type name :: String.t() | nil

  @typedoc "Two-letter UF abbreviation."
  @type abbreviation :: String.t() | nil

  @typedoc "Persisted or newly built state record."
  @type t :: %__MODULE__{
          id: id(),
          name: name(),
          abbreviation: abbreviation()
        }
end
