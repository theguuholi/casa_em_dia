defmodule CasaEmDia.Budgets.Budget do
  @moduledoc "One project's real-budget assumptions. Area, location, standard and capital remain in their source records. The reserve is derived from work type, property age and standard."
  use Ecto.Schema
  import Ecto.Changeset
  alias CasaEmDia.Projects.Project
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "project_budgets" do
    belongs_to :project, Project
    field :fee_per_m2, Money.Ecto.Amount.Type, default: Money.new(8000)
    field :foundation_percent, :decimal, default: Decimal.new(6)
    field :legal_percent, :decimal, default: Decimal.new(4)

    field :work_type, Ecto.Enum,
      values: [:new_construction, :renovation],
      default: :new_construction

    field :property_age, Ecto.Enum,
      values: [:not_applicable, :up_to_20, :over_20],
      default: :not_applicable

    field :calculation_mode, Ecto.Enum, values: [:reference, :per_m2, :total], default: :reference
    field :custom_amount, Money.Ecto.Amount.Type
    field :custom_unit_amount, Money.Ecto.Amount.Type
    field :reserve_override, :decimal
    field :lock_version, :integer, default: 1
    timestamps(type: :utc_datetime)
  end

  @typedoc "Selected source of the construction subtotal."
  @type calculation_mode :: :reference | :per_m2 | :total
  @typedoc "User supplied total or unit cost, excluding land and reserve."
  @type custom_amount :: Money.t() | nil
  @typedoc "User supplied cost per built square meter. Separate from the total to avoid reinterpretation on mode changes."
  @type custom_unit_amount :: Money.t() | nil
  @typedoc "Optional reserve percentage; nil preserves the reference recommendation."
  @type reserve_override :: Decimal.t() | nil
  @typedoc "Budget UUID."
  @type id :: Ecto.UUID.t() | nil
  @typedoc "Owning project, assigned by the context."
  @type project_id :: Ecto.UUID.t() | nil
  @typedoc "Parent project when preloaded."
  @type project :: Project.t() | Ecto.Association.NotLoaded.t() | nil
  @typedoc "Design fee per built square meter; worksheet starting assumption is 80 reais."
  @type fee_per_m2 :: Money.t() | nil
  @typedoc "Special foundation as a percentage of base construction cost."
  @type foundation_percent :: Decimal.t() | nil
  @typedoc "Legal and regularization costs as a percentage of base construction cost."
  @type legal_percent :: Decimal.t() | nil
  @typedoc "Work type selecting the technical reserve rule."
  @type work_type :: :new_construction | :renovation | nil
  @typedoc "Age category for the renovation reserve rule."
  @type property_age :: :not_applicable | :up_to_20 | :over_20 | nil
  @typedoc "Optimistic lock revision."
  @type lock_version :: pos_integer()
  @typedoc "Creation timestamp."
  @type inserted_at :: DateTime.t() | nil
  @typedoc "Last update timestamp."
  @type updated_at :: DateTime.t() | nil
  @typedoc "Persisted or initial budget assumptions."
  @type t :: %__MODULE__{
          calculation_mode: calculation_mode(),
          custom_amount: custom_amount(),
          custom_unit_amount: custom_unit_amount(),
          reserve_override: reserve_override(),
          id: id(),
          project_id: project_id(),
          project: project(),
          fee_per_m2: fee_per_m2(),
          foundation_percent: foundation_percent(),
          legal_percent: legal_percent(),
          work_type: work_type(),
          property_age: property_age(),
          lock_version: lock_version(),
          inserted_at: inserted_at(),
          updated_at: updated_at()
        }

  @editable ~w(fee_per_m2 foundation_percent legal_percent work_type property_age calculation_mode custom_amount custom_unit_amount reserve_override)a
  @doc "Casts editable assumptions and validates money and percentage bounds; never accepts derived totals or ownership."
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(budget, attrs) do
    attrs =
      Map.new(attrs, fn
        {key, ""} when key in [:reserve_override, "reserve_override"] -> {key, nil}
        pair -> pair
      end)

    budget
    |> cast(attrs, @editable, empty_values: [])
    |> validate_required([
      :fee_per_m2,
      :foundation_percent,
      :legal_percent,
      :work_type,
      :property_age,
      :calculation_mode
    ])
    |> validate_basis()
    |> validate_number(:reserve_override, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
    |> validate_change(:reserve_override, &precision/2)
    |> check_constraint(:calculation_mode, name: :project_budgets_valid_basis)
    |> validate_change(:fee_per_m2, &money_bounds/2)
    |> validate_number(:foundation_percent,
      greater_than_or_equal_to: 0,
      less_than_or_equal_to: 100
    )
    |> validate_number(:legal_percent, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
    |> validate_change(:foundation_percent, &precision/2)
    |> validate_change(:legal_percent, &precision/2)
    |> unique_constraint(:project_id,
      message: "outro salvamento foi realizado; recarregue a página"
    )
    |> foreign_key_constraint(:project_id)
    |> check_constraint(:fee_per_m2, name: :project_budgets_valid_numbers)
    |> check_constraint(:work_type, name: :project_budgets_valid_work_type)
    |> check_constraint(:property_age, name: :project_budgets_valid_age)
  end

  defp validate_basis(changeset) do
    changeset =
      Enum.reduce([:custom_amount, :custom_unit_amount], changeset, fn field, acc ->
        validate_change(acc, field, &positive_money/2)
      end)

    case get_field(changeset, :calculation_mode) do
      :total -> validate_required(changeset, [:custom_amount])
      :per_m2 -> validate_required(changeset, [:custom_unit_amount])
      _ -> changeset
    end
  end

  defp positive_money(field, value) do
    if value.amount > 0 and value.amount <= 2_147_483_647,
      do: [],
      else: [{field, "informe um valor maior que zero e até 21474836.47"}]
  end

  defp money_bounds(field, %Money{amount: amount}) do
    if amount >= 0 and amount <= 2_147_483_647,
      do: [],
      else: [{field, "informe um valor entre 0 e 21474836.47"}]
  end

  defp precision(field, value) do
    if Decimal.equal?(value, Decimal.round(value, 4)),
      do: [],
      else: [{field, "use no máximo quatro casas decimais"}]
  end
end
