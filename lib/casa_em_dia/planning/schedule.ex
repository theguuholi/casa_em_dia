defmodule CasaEmDia.Planning.Schedule do
  @moduledoc "The private planning aggregate for one project. Technical dates and safety margin are separate from its target months. No financial data is stored."
  use Ecto.Schema
  import Ecto.Changeset
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "project_schedules" do
    field :project_id, :binary_id
    field :start_date, :date
    field :margin_percent, :integer, default: 15
    field :template_applied_at, :utc_datetime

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
  @type start_date :: Date.t() | nil
  @typedoc "Separate planning safety margin, not added to stored dates."
  @type margin_percent :: 0..100
  @typedoc "When the initial template was applied, nil until first application."
  @type template_applied_at :: DateTime.t() | nil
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
          start_date: start_date(),
          margin_percent: margin_percent(),
          template_applied_at: template_applied_at(),
          stages: stages(),
          dependencies: dependencies(),
          inserted_at: inserted_at(),
          updated_at: updated_at()
        }

  @doc "Validates optional start reference and a separate safety margin; ownership and template marker are protected."
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(schedule, attrs) do
    schedule
    |> cast(attrs, [:start_date, :margin_percent])
    |> validate_required([:project_id, :margin_percent])
    |> validate_number(:margin_percent, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
    |> unique_constraint(:project_id)
    |> foreign_key_constraint(:project_id)
    |> check_constraint(:margin_percent, name: :project_schedules_margin)
  end

  @doc "Derives the overall planned interval from stage dates. A bound remains unknown if any stage lacks that endpoint."
  @spec period([CasaEmDia.Planning.Stage.t()]) :: %{
          planned_start: Date.t() | nil,
          planned_end: Date.t() | nil
        }
  def period(stages) do
    %{
      planned_start: bound(stages, :planned_start, &Enum.min(&1, Date)),
      planned_end: bound(stages, :planned_end, &Enum.max(&1, Date))
    }
  end

  defp bound(stages, field, aggregate) do
    dates = Enum.map(stages, &Map.fetch!(&1, field))
    if dates == [] or nil in dates, do: nil, else: aggregate.(dates)
  end
end
