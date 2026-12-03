defmodule CasaEmDia.Decisions.Decision do
  @moduledoc "Project-owned inputs for comparing housing paths. Reference area, land price, standard and target months belong to their source records and are never duplicated here."
  use Ecto.Schema
  import Ecto.Changeset
  alias CasaEmDia.Projects.Project

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "project_decisions" do
    belongs_to :project, Project
    field :ready_price, Money.Ecto.Amount.Type
    field :monthly_rent, Money.Ecto.Amount.Type
    field :property_condition, Ecto.Enum, values: [:good, :regular, :poor]
    field :tolerance, Ecto.Enum, values: [:low, :medium, :high]
    field :management_time, :boolean
    field :has_land, :boolean
    field :has_property, :boolean
    field :lock_version, :integer, default: 1
    timestamps(type: :utc_datetime)
  end

  @typedoc "Decision UUID."
  @type id :: Ecto.UUID.t() | nil
  @typedoc "Owning project, assigned by the context."
  @type project_id :: Ecto.UUID.t() | nil
  @typedoc "Parent project when loaded."
  @type project :: Project.t() | Ecto.Association.NotLoaded.t() | nil
  @typedoc "Equivalent ready property price, nil until supplied."
  @type ready_price :: Money.t() | nil
  @typedoc "Monthly rent for the waiting scenario."
  @type monthly_rent :: Money.t() | nil
  @typedoc "Condition of a property considered for renovation."
  @type property_condition :: :good | :regular | :poor | nil
  @typedoc "Tolerance for unforeseen issues; does not affect formulas."
  @type tolerance :: :low | :medium | :high | nil
  @typedoc "Whether the owner has time to manage work."
  @type management_time :: boolean() | nil
  @typedoc "Explicit ownership answer, independent of the land dossier."
  @type has_land :: boolean() | nil
  @typedoc "Whether the owner has a property available for renovation."
  @type has_property :: boolean() | nil
  @typedoc "Optimistic lock revision."
  @type lock_version :: pos_integer()
  @typedoc "Creation timestamp."
  @type inserted_at :: DateTime.t() | nil
  @typedoc "Last update timestamp."
  @type updated_at :: DateTime.t() | nil
  @typedoc "Saved or partially filled comparison inputs."
  @type t :: %__MODULE__{
          id: id(),
          project_id: project_id(),
          project: project(),
          ready_price: ready_price(),
          monthly_rent: monthly_rent(),
          property_condition: property_condition(),
          tolerance: tolerance(),
          management_time: management_time(),
          has_land: has_land(),
          has_property: has_property(),
          lock_version: lock_version(),
          inserted_at: inserted_at(),
          updated_at: updated_at()
        }

  @doc "Validates progressive inputs, ignoring protected IDs and source-derived values."
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(decision, attrs) do
    decision
    |> cast(attrs, [
      :ready_price,
      :monthly_rent,
      :property_condition,
      :tolerance,
      :management_time,
      :has_land,
      :has_property
    ])
    |> validate_change(:ready_price, &validate_money/2)
    |> validate_change(:monthly_rent, &validate_money/2)
    |> unique_constraint(:project_id,
      message: "outro salvamento foi realizado; recarregue a página"
    )
    |> foreign_key_constraint(:project_id)
    |> check_constraint(:ready_price, name: :project_decisions_valid_amounts)
    |> check_constraint(:property_condition, name: :project_decisions_valid_condition)
    |> check_constraint(:tolerance, name: :project_decisions_valid_tolerance)
  end

  defp validate_money(field, %Money{amount: amount}) do
    if amount >= 0 and amount <= 2_147_483_647,
      do: [],
      else: [{field, "informe um valor entre 0 e 21474836.47"}]
  end
end
