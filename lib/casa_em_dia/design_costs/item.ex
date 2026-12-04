defmodule CasaEmDia.DesignCosts.Item do
  @moduledoc "Per-discipline agreement and checklist data embedded in an owned project. Delivery completion is independent of contracts and payments."
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key false
  embedded_schema do
    field :responsible, :string
    field :due_on, :date
    field :contracted, Money.Ecto.Amount.Type
    field :notes, :string
    field :before, {:array, :string}, default: []
    field :delivery, {:array, :string}, default: []
  end

  @typedoc "Professional identified by the owner, or nil before assignment."
  @type responsible :: String.t() | nil
  @typedoc "Agreed delivery date, or nil before agreement."
  @type due_on :: Date.t() | nil
  @typedoc "Contracted amount in cents, independent of estimates and payments."
  @type contracted :: Money.t() | nil
  @typedoc "Scope, exclusions and agreement notes."
  @type notes :: String.t() | nil
  @typedoc "Confirmed pre-contract checklist keys."
  @type before :: [String.t()]
  @typedoc "Confirmed delivery checklist keys."
  @type delivery :: [String.t()]
  @typedoc "Agreement and checklist state for one fixed discipline."
  @type t :: %__MODULE__{
          responsible: responsible(),
          due_on: due_on(),
          contracted: contracted(),
          notes: notes(),
          before: before(),
          delivery: delivery()
        }

  @doc "Validates optional agreement fields and the checklist keys applicable to this discipline."
  @spec changeset(t(), map(), String.t()) :: Ecto.Changeset.t()
  def changeset(item, attrs, key) do
    item
    |> cast(attrs, [:responsible, :due_on, :contracted, :notes, :before, :delivery])
    |> validate_length(:responsible, max: 200)
    |> validate_length(:notes, max: 2000)
    |> validate_subset(:before, Enum.map(CasaEmDia.DesignCosts.Checklist.before(), & &1.key))
    |> validate_subset(
      :delivery,
      Enum.map(CasaEmDia.DesignCosts.Checklist.delivery(key), & &1.key)
    )
    |> validate_change(:contracted, fn :contracted, value ->
      if value.amount >= 0 and value.amount <= 2_147_483_647,
        do: [],
        else: [contracted: "informe um valor entre 0.00 e 21474836.47"]
    end)
    |> validate_format_input(attrs)
  end

  defp validate_format_input(changeset, attrs) do
    value = Map.get(attrs, "contracted", Map.get(attrs, :contracted))

    if is_binary(value) and String.trim(value) != "" and
         not Regex.match?(
           ~r/\A(?:[0-9]+(?:\.[0-9]{1,2})?|R\$(?:[0-9]+|[0-9]{1,3}(?:,[0-9]{3})+)\.[0-9]{2})\z/,
           String.trim(value)
         ) do
      changeset
      |> delete_change(:contracted)
      |> add_error(:contracted, "use ponto para os centavos, sem separador de milhares")
    else
      changeset
    end
  end
end
