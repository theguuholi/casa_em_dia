defmodule CasaEmDia.Planning.Dependency do
  @moduledoc "A directed coordination dependency inside one project. Cycles are rejected under the project lock; dependencies do not invent chronological dates."
  use Ecto.Schema
  import Ecto.Changeset
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "stage_dependencies" do
    field :project_id, :binary_id
    field :predecessor_id, :binary_id
    field :successor_id, :binary_id
    field :kind, Ecto.Enum, values: [:finish_to_start, :start_to_start], default: :finish_to_start
    timestamps(type: :utc_datetime)
  end

  @typedoc "Stable UUID, nil before insertion."
  @type id :: Ecto.UUID.t() | nil
  @typedoc "Project containing both endpoints."
  @type project_id :: Ecto.UUID.t() | nil
  @typedoc "Preceding stage UUID."
  @type predecessor_id :: Ecto.UUID.t() | nil
  @typedoc "Dependent stage UUID."
  @type successor_id :: Ecto.UUID.t() | nil
  @typedoc "Coordination relation; start-to-start permits parallel stages."
  @type kind :: :finish_to_start | :start_to_start
  @typedoc "Creation timestamp."
  @type inserted_at :: DateTime.t() | nil
  @typedoc "Last update timestamp."
  @type updated_at :: DateTime.t() | nil
  @typedoc "Validated dependency data."
  @type t :: %__MODULE__{
          id: id(),
          project_id: project_id(),
          predecessor_id: predecessor_id(),
          successor_id: successor_id(),
          kind: kind(),
          inserted_at: inserted_at(),
          updated_at: updated_at()
        }

  @doc "Validates relation type and distinct endpoints; the context checks ownership and cycles."
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(dependency, attrs) do
    dependency
    |> cast(attrs, [:kind])
    |> validate_required([:project_id, :predecessor_id, :successor_id, :kind])
    |> foreign_key_constraint(:predecessor_id, name: :stage_dependencies_predecessor_project_fkey)
    |> foreign_key_constraint(:successor_id, name: :stage_dependencies_successor_project_fkey)
    |> unique_constraint([:predecessor_id, :successor_id])
    |> check_constraint(:successor_id, name: :stage_dependencies_distinct)
    |> check_constraint(:kind, name: :stage_dependencies_kind)
  end
end
