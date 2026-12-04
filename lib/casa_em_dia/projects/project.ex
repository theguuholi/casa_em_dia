defmodule CasaEmDia.Projects.Project do
  @moduledoc """
  A construction project owned by one account. It stores the free-form address
  and household goals, while the city is an IBGE reference. State selection is
  virtual and checked against the city; ownership is assigned by Projects.
  """
  use Ecto.Schema
  import Ecto.Changeset

  alias CasaEmDia.Accounts.User
  alias CasaEmDia.Budgets.Budget
  alias CasaEmDia.Decisions.Decision
  alias CasaEmDia.Geography
  alias CasaEmDia.Geography.City
  alias CasaEmDia.Lands.ProjectLand
  alias CasaEmDia.Programs.Program

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "projects" do
    field :design_items, :map, default: %{}
    field :design_checked_items, {:array, :string}, default: []
    field :name, :string
    field :address, :string
    field :address_key, :string
    field :state_id, :integer, virtual: true
    field :available_capital, Money.Ecto.Amount.Type
    field :financing_approved, :boolean, default: false
    field :target_months, :integer
    field :current_residents, :integer
    field :future_residents, :integer
    field :construction_standard, Ecto.Enum, values: [:low, :normal, :high]
    belongs_to :city, City, foreign_key: :city_ibge_code, type: :integer
    belongs_to :owner, User
    has_one :program, Program
    has_one :decision, Decision
    has_one :budget, Budget
    has_one :land, ProjectLand

    timestamps(type: :utc_datetime)
  end

  @typedoc "Per-discipline agreement and checklist state, maintained by DesignCosts."
  @type design_items :: map()

  @typedoc "Completed design checklist keys, maintained by DesignCosts independently of payments."
  @type design_checked_items :: [String.t()]

  @typedoc "Project UUID, assigned on creation."
  @type id :: Ecto.UUID.t() | nil

  @typedoc "Project name, at most 120 characters."
  @type name :: String.t() | nil

  @typedoc "Free-form street address, including unit when applicable."
  @type address :: String.t() | nil

  @typedoc "Internal normalized address for non-blocking duplicate hints."
  @type address_key :: String.t() | nil

  @typedoc "Virtual selected state, not stored in projects."
  @type state_id :: pos_integer() | nil

  @typedoc "Official municipality foreign key."
  @type city_ibge_code :: pos_integer() | nil

  @typedoc "Municipality with state when preloaded."
  @type city :: City.t() | Ecto.Association.NotLoaded.t() | nil

  @typedoc "Account owning the project; never cast from user input."
  @type owner_id :: Ecto.UUID.t() | nil

  @typedoc "Owning account when preloaded."
  @type owner :: User.t() | Ecto.Association.NotLoaded.t() | nil

  @typedoc "Room program when preloaded; nil until the first save."
  @type program :: Program.t() | Ecto.Association.NotLoaded.t() | nil

  @typedoc "Housing path comparison when loaded."
  @type decision :: Decision.t() | Ecto.Association.NotLoaded.t() | nil

  @typedoc "Land dossier when preloaded; nil until registered."
  @type land :: ProjectLand.t() | Ecto.Association.NotLoaded.t() | nil

  @typedoc "Available capital in reais, nil until informed."
  @type available_capital :: Money.t() | nil
  @typedoc "Real-budget assumptions when preloaded."
  @type budget :: Budget.t() | Ecto.Association.NotLoaded.t() | nil

  @typedoc "Whether financing is approved."
  @type financing_approved :: boolean() | nil

  @typedoc "Desired number of months until moving in."
  @type target_months :: pos_integer() | nil

  @typedoc "Current household size."
  @type current_residents :: pos_integer() | nil

  @typedoc "Expected household size in 10–15 years."
  @type future_residents :: pos_integer() | nil

  @typedoc "Intended construction standard, stored as a string."
  @type construction_standard :: :low | :normal | :high | nil

  @typedoc "Project creation timestamp."
  @type inserted_at :: DateTime.t() | nil

  @typedoc "Last project update timestamp."
  @type updated_at :: DateTime.t() | nil

  @typedoc "Persisted or newly built project record."
  @type t :: %__MODULE__{
          id: id(),
          design_checked_items: design_checked_items(),
          design_items: design_items(),
          name: name(),
          address: address(),
          address_key: address_key(),
          state_id: state_id(),
          city_ibge_code: city_ibge_code(),
          city: city(),
          owner_id: owner_id(),
          owner: owner(),
          program: program(),
          decision: decision(),
          budget: budget(),
          land: land(),
          available_capital: available_capital(),
          financing_approved: financing_approved(),
          target_months: target_months(),
          current_residents: current_residents(),
          future_residents: future_residents(),
          construction_standard: construction_standard(),
          inserted_at: inserted_at(),
          updated_at: updated_at()
        }

  @editable ~w(name address state_id city_ibge_code financing_approved target_months current_residents future_residents construction_standard)a

  @doc "Validates editable project data, city/state consistency and numeric goals; never accepts ownership or normalized-address overrides."
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(project, attrs) do
    project
    |> cast(attrs, [:available_capital | @editable])
    |> validate_change(:available_capital, &validate_capital/2)
    |> update_change(:name, &String.trim/1)
    |> update_change(:address, &String.trim/1)
    |> validate_required(@editable)
    |> validate_length(:name, min: 2, max: 120)
    |> validate_length(:address, min: 3, max: 300)
    |> validate_number(:target_months, greater_than: 0, less_than_or_equal_to: 2_147_483_647)
    |> validate_number(:current_residents, greater_than: 0, less_than_or_equal_to: 2_147_483_647)
    |> validate_number(:future_residents, greater_than: 0, less_than_or_equal_to: 2_147_483_647)
    |> validate_city()
    |> normalize_address()
    |> foreign_key_constraint(:city_ibge_code)
    |> foreign_key_constraint(:owner_id)
    |> check_constraint(:available_capital, name: :projects_valid_capital)
    |> check_constraint(:target_months, name: :projects_positive_months)
    |> check_constraint(:current_residents, name: :projects_positive_current_residents)
    |> check_constraint(:future_residents, name: :projects_positive_future_residents)
  end

  defp validate_city(%{valid?: true} = changeset) do
    if Geography.city_in_state?(
         get_field(changeset, :city_ibge_code),
         get_field(changeset, :state_id)
       ) do
      changeset
    else
      add_error(changeset, :city_ibge_code, "selecione uma cidade do estado informado")
    end
  end

  defp validate_city(changeset), do: changeset

  defp validate_capital(field, %Money{amount: amount}) do
    if amount >= 0 and amount <= 2_147_483_647,
      do: [],
      else: [{field, "informe um valor entre 0 e 21474836.47"}]
  end

  defp normalize_address(changeset) do
    case get_field(changeset, :address) do
      nil ->
        changeset

      address ->
        put_change(
          changeset,
          :address_key,
          address |> String.downcase() |> String.replace(~r/\s+/u, " ") |> String.trim()
        )
    end
  end
end
