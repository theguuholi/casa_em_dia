defmodule CasaEmDia.DesignCosts.Expense do
  @moduledoc "A payment in a fixed item of Projects and Approvals. Ownership comes from its project; estimates are never recorded as payments."
  use Ecto.Schema
  import Ecto.Changeset
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "project_design_expenses" do
    belongs_to :project, CasaEmDia.Projects.Project

    field :item, Ecto.Enum,
      values: [:architecture, :structural, :electrical, :plumbing, :coordination, :approvals]

    field :amount, Money.Ecto.Amount.Type
    field :paid_on, :date
    field :description, :string
    field :lock_version, :integer, default: 1
    timestamps(type: :utc_datetime)
  end

  @typedoc "Payment identifier, absent before insert."
  @type id :: Ecto.UUID.t() | nil
  @typedoc "Owned project identifier assigned by the context."
  @type project_id :: Ecto.UUID.t() | nil
  @typedoc "Project association, normally not loaded."
  @type project :: CasaEmDia.Projects.Project.t() | Ecto.Association.NotLoaded.t() | nil
  @typedoc "Fixed item within Projects and Approvals."
  @type item ::
          :architecture | :structural | :electrical | :plumbing | :coordination | :approvals | nil
  @typedoc "Positive payment amount, at most 2147483647 cents."
  @type amount :: Money.t() | nil
  @typedoc "User reported payment date."
  @type paid_on :: Date.t() | nil
  @typedoc "Payment description or justification."
  @type description :: String.t() | nil
  @typedoc "Revision used to reject edits made from an outdated form."
  @type lock_version :: pos_integer()
  @typedoc "Database creation time."
  @type inserted_at :: DateTime.t() | nil
  @typedoc "Database update time."
  @type updated_at :: DateTime.t() | nil
  @typedoc "Persisted payment or unsaved form data."
  @type t :: %__MODULE__{
          id: id(),
          project_id: project_id(),
          project: project(),
          item: item(),
          amount: amount(),
          paid_on: paid_on(),
          description: description(),
          lock_version: lock_version(),
          inserted_at: inserted_at(),
          updated_at: updated_at()
        }

  @doc "Validates payment fields without accepting project ownership or identifiers from input."
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(expense, attrs) do
    expense
    |> cast(attrs, [:item, :amount, :paid_on, :description])
    |> update_change(:description, &String.trim(&1 || ""))
    |> validate_required([:item, :amount, :paid_on, :description])
    |> validate_length(:description, max: 1000)
    |> validate_change(:amount, fn :amount, money ->
      if (money && money.amount > 0) and money.amount <= 2_147_483_647,
        do: [],
        else: [amount: "informe um valor entre 0.01 e 21474836.47"]
    end)
    |> validate_amount_format(attrs)
    |> foreign_key_constraint(:project_id)
    |> check_constraint(:amount, name: :design_expenses_positive_amount)
    |> check_constraint(:item, name: :design_expenses_valid_item)
    |> check_constraint(:description, name: :design_expenses_description)
  end

  defp validate_amount_format(changeset, attrs) do
    case Map.get(attrs, :amount, Map.get(attrs, "amount")) do
      value when is_binary(value) ->
        if Regex.match?(
             ~r/\A(?:[0-9]+(?:\.[0-9]{1,2})?|R\$(?:[0-9]+|[0-9]{1,3}(?:,[0-9]{3})+)\.[0-9]{2})\z/,
             String.trim(value)
           ) do
          changeset
        else
          changeset
          |> delete_change(:amount)
          |> add_error(
            :amount,
            "use ponto para os centavos, sem separador de milhares (ex.: 1050.50)"
          )
        end

      _ ->
        changeset
    end
  end
end
