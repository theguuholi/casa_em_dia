defmodule CasaEmDia.Planning.Schedule do
  @moduledoc "The private planning aggregate for one project. Technical dates and safety margin are separate from its target months. No financial data is stored."
  use Ecto.Schema
  import Ecto.Changeset
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "project_schedules" do
    field :project_id, :binary_id
    field :planned_start, :date
    field :planned_end, :date
    field :margin_percent, :integer, default: 15
    field :template_version, :integer, default: 0

    has_many :stages, CasaEmDia.Planning.Stage,
      foreign_key: :project_id,
      references: :project_id,
      preload_order: [asc: :position]

    has_many :dependencies, CasaEmDia.Planning.Dependency,
      foreign_key: :project_id,
      references: :project_id

    timestamps(type: :utc_datetime)
  end

  @typedoc "Stable UUID, nil before insertion."
  @type id :: Ecto.UUID.t() | nil
  @typedoc "Owned project assigned by the scoped context."
  @type project_id :: Ecto.UUID.t() | nil
  @typedoc "Explicit planned start, unknown until informed."
  @type planned_start :: Date.t() | nil
  @typedoc "Technical planned end, distinct from the household target."
  @type planned_end :: Date.t() | nil
  @typedoc "Separate planning safety margin, not added to stored dates."
  @type margin_percent :: 0..100
  @typedoc "Initial template version applied by the context."
  @type template_version :: non_neg_integer()
  @typedoc "Stages loaded only when requested."
  @type stages :: [CasaEmDia.Planning.Stage.t()] | Ecto.Association.NotLoaded.t()
  @typedoc "Dependencies loaded only when requested."
  @type dependencies :: [CasaEmDia.Planning.Dependency.t()] | Ecto.Association.NotLoaded.t()
  @typedoc "Creation timestamp."
  @type inserted_at :: DateTime.t() | nil
  @typedoc "Last update timestamp."
  @type updated_at :: DateTime.t() | nil
  @typedoc "Validated schedule data."
  @type t :: %__MODULE__{
          id: id(),
          project_id: project_id(),
          planned_start: planned_start(),
          planned_end: planned_end(),
          margin_percent: margin_percent(),
          template_version: template_version(),
          stages: stages(),
          dependencies: dependencies(),
          inserted_at: inserted_at(),
          updated_at: updated_at()
        }

  @doc "Validates optional planning dates and a separate safety margin; ownership and template version are protected."
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(schedule, attrs) do
    schedule
    |> cast(attrs, [:planned_start, :planned_end, :margin_percent])
    |> validate_required([:project_id, :margin_percent])
    |> validate_number(:margin_percent, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
    |> CasaEmDia.Planning.Dates.validate(:planned_start, :planned_end)
    |> unique_constraint(:project_id)
    |> foreign_key_constraint(:project_id)
    |> check_constraint(:margin_percent, name: :project_schedules_margin)
    |> check_constraint(:planned_end, name: :project_schedules_dates)
  end
end
