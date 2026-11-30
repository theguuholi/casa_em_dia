defmodule CasaEmDia.Geography.City do
  @moduledoc "Read-only IBGE municipalities linked to their federative unit for address selection."
  use Ecto.Schema

  @primary_key {:id, :integer, autogenerate: false}
  schema "cities" do
    field :name, :string
    field :search_name, :string
    belongs_to :state, CasaEmDia.Geography.State, type: :integer
  end

  @typedoc "Official IBGE municipality code."
  @type id :: pos_integer() | nil

  @typedoc "Official municipality name."
  @type name :: String.t() | nil

  @typedoc "Lowercase unaccented name used for search."
  @type search_name :: String.t() | nil

  @typedoc "IBGE code of the federative unit."
  @type state_id :: pos_integer() | nil

  @typedoc "Federative unit when preloaded."
  @type state :: CasaEmDia.Geography.State.t() | Ecto.Association.NotLoaded.t() | nil

  @typedoc "Persisted or newly built city record."
  @type t :: %__MODULE__{
          id: id(),
          name: name(),
          search_name: search_name(),
          state_id: state_id(),
          state: state()
        }
end
