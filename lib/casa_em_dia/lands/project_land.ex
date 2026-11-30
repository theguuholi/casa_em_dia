defmodule CasaEmDia.Lands.ProjectLand do
  @moduledoc "One optional land dossier per project. Editable estimates remain distinct from technical verification; ownership comes from the project."
  use Ecto.Schema
  import Ecto.Changeset
  alias CasaEmDia.Currency
  alias CasaEmDia.Lands.LandCheck

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "project_lands" do
    field :project_id, :binary_id
    field :asking_price, Money.Ecto.Amount.Type
    field :market_reference_price, Money.Ecto.Amount.Type
    field :market_reference_date, :date
    field :market_reference_source, :string
    field :area_m2, :decimal
    field :slope_percent, :decimal

    field :property_type, Ecto.Enum,
      values: [:urban, :condominium, :rural, :unknown],
      default: :unknown

    field :solar_orientation, Ecto.Enum,
      values: [
        :north,
        :northeast,
        :east,
        :southeast,
        :south,
        :southwest,
        :west,
        :northwest,
        :unknown
      ],
      default: :unknown

    field :water_availability, Ecto.Enum,
      values: [:available, :unavailable, :unknown],
      default: :unknown

    field :sewage_availability, Ecto.Enum,
      values: [:available, :unavailable, :unknown],
      default: :unknown

    field :individual_registration, Ecto.Enum, values: [:yes, :no, :unknown], default: :unknown
    field :infrastructure_estimate, Money.Ecto.Amount.Type
    field :construction_base_estimate, Money.Ecto.Amount.Type
    field :containment_rate, :decimal
    field :notes, :string
    field :analysis_version, :string, default: "v1"
    has_many :checks, LandCheck, on_replace: :mark_as_invalid, preload_order: [asc: :key]
    timestamps(type: :utc_datetime)
  end

  @typedoc "Asking price in the land record."
  @type asking_price :: Money.t() | nil

  @typedoc "Market reference price in the land record."
  @type market_reference_price :: Money.t() | nil

  @typedoc "Market reference date in the land record."
  @type market_reference_date :: Date.t() | nil

  @typedoc "Market reference source in the land record."
  @type market_reference_source :: String.t() | nil

  @typedoc "Area m2 in the land record."
  @type area_m2 :: Decimal.t() | nil

  @typedoc "Slope percent in the land record."
  @type slope_percent :: Decimal.t() | nil

  @typedoc "Property type in the land record."
  @type property_type :: :urban | :condominium | :rural | :unknown

  @typedoc "Solar orientation in the land record."
  @type solar_orientation ::
          :north
          | :northeast
          | :east
          | :southeast
          | :south
          | :southwest
          | :west
          | :northwest
          | :unknown

  @typedoc "Water availability in the land record."
  @type water_availability :: :available | :unavailable | :unknown

  @typedoc "Sewage availability in the land record."
  @type sewage_availability :: :available | :unavailable | :unknown

  @typedoc "Individual registration in the land record."
  @type individual_registration :: :yes | :no | :unknown

  @typedoc "Infrastructure estimate in the land record."
  @type infrastructure_estimate :: Money.t() | nil

  @typedoc "Construction base estimate in the land record."
  @type construction_base_estimate :: Money.t() | nil

  @typedoc "Containment rate in the land record."
  @type containment_rate :: Decimal.t() | nil

  @typedoc "Notes in the land record."
  @type notes :: String.t() | nil

  @typedoc "Id in the land record."
  @type id :: Ecto.UUID.t() | nil

  @typedoc "Project id in the land record."
  @type project_id :: Ecto.UUID.t() | nil

  @typedoc "Analysis version in the land record."
  @type analysis_version :: String.t()

  @typedoc "Checks in the land record."
  @type checks :: [LandCheck.t()] | Ecto.Association.NotLoaded.t()

  @typedoc "Inserted at in the land record."
  @type inserted_at :: DateTime.t() | nil

  @typedoc "Updated at in the land record."
  @type updated_at :: DateTime.t() | nil

  @typedoc "Persisted or newly built land dossier."
  @type t :: %__MODULE__{
          asking_price: asking_price(),
          market_reference_price: market_reference_price(),
          market_reference_date: market_reference_date(),
          market_reference_source: market_reference_source(),
          area_m2: area_m2(),
          slope_percent: slope_percent(),
          property_type: property_type(),
          solar_orientation: solar_orientation(),
          water_availability: water_availability(),
          sewage_availability: sewage_availability(),
          individual_registration: individual_registration(),
          infrastructure_estimate: infrastructure_estimate(),
          construction_base_estimate: construction_base_estimate(),
          containment_rate: containment_rate(),
          notes: notes(),
          id: id(),
          project_id: project_id(),
          analysis_version: analysis_version(),
          checks: checks(),
          inserted_at: inserted_at(),
          updated_at: updated_at()
        }

  @editable ~w(asking_price market_reference_price market_reference_date market_reference_source area_m2 slope_percent property_type solar_orientation water_availability sewage_availability individual_registration infrastructure_estimate construction_base_estimate containment_rate notes)a
  @amounts ~w(asking_price market_reference_price infrastructure_estimate construction_base_estimate)a

  @doc "Validates the dossier and the complete fixed checklist, stamping changed answers with the trusted actor."
  @spec changeset(t(), map(), Ecto.UUID.t()) :: Ecto.Changeset.t()
  def changeset(land, attrs, actor_id) do
    land
    |> prepare_checks(attrs)
    |> cast(attrs, @editable -- @amounts)
    |> Currency.cast_fields(@amounts)
    |> validate_required([
      :area_m2,
      :property_type,
      :solar_orientation,
      :water_availability,
      :sewage_availability,
      :individual_registration
    ])
    |> validate_number(:area_m2, greater_than: 0, less_than_or_equal_to: 1_000_000_000)
    |> validate_number(:slope_percent, greater_than_or_equal_to: 0, less_than_or_equal_to: 1_000)
    |> validate_number(:containment_rate, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
    |> validate_amounts()
    |> validate_precision()
    |> validate_length(:market_reference_source, max: 300)
    |> validate_length(:notes, max: 5_000)
    |> cast_assoc(:checks, with: &LandCheck.changeset(&1, &2, actor_id), required: true)
    |> validate_checklist()
    |> unique_constraint(:project_id, message: "este projeto já possui uma ficha de terreno")
    |> foreign_key_constraint(:project_id)
    |> check_constraint(:area_m2, name: :project_lands_valid_numbers)
  end

  defp prepare_checks(%{__meta__: %{state: :built}} = land, attrs) do
    if Map.has_key?(attrs, :checks) or Map.has_key?(attrs, "checks"),
      do: %{land | checks: []},
      else: land
  end

  defp prepare_checks(land, _attrs), do: land

  defp validate_precision(changeset) do
    Enum.reduce([:area_m2, :slope_percent, :containment_rate], changeset, fn field, acc ->
      validate_change(acc, field, &decimal_precision/2)
    end)
  end

  defp decimal_precision(field, value) do
    if Decimal.equal?(value, Decimal.round(value, 4)),
      do: [],
      else: [{field, "use no máximo quatro casas decimais"}]
  end

  defp validate_amounts(changeset) do
    Enum.reduce(@amounts, changeset, fn field, acc ->
      validate_change(acc, field, &money_bounds/2)
    end)
  end

  defp money_bounds(field, %Money{amount: amount}) do
    cond do
      amount < 0 -> [{field, "must be greater than or equal to 0"}]
      amount > 99_999_999_999_900 -> [{field, "must be less than or equal to 999999999999"}]
      true -> []
    end
  end

  defp validate_checklist(changeset) do
    keys = changeset |> get_field(:checks) |> Enum.map(& &1.key) |> Enum.sort()

    if keys == Enum.sort(LandCheck.keys()),
      do: changeset,
      else: add_error(changeset, :checks, "mantenha todas as verificações, sem duplicar itens")
  end
end
