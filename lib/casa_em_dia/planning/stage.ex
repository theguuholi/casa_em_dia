defmodule CasaEmDia.Planning.Stage do
  @moduledoc "An ordered project stage with distinct planned and actual dates. Checklist progress records user reports, not verified physical completion."
  use Ecto.Schema
  import Ecto.Changeset
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "project_stages" do
    field :project_id, :binary_id
    field :name, :string
    field :description, :string
    field :position, :integer

    field :status, Ecto.Enum,
      values: [:not_started, :in_progress, :blocked, :completed, :not_applicable],
      default: :not_started

    field :planned_start, :date
    field :planned_end, :date
    field :actual_start, :date
    field :actual_end, :date
    field :lock_version, :integer, default: 1
    embeds_many :checklist, CasaEmDia.Planning.CheckItem, on_replace: :delete
    timestamps(type: :utc_datetime)
  end

  @typedoc "Stable UUID, nil before insertion."
  @type id :: Ecto.UUID.t() | nil
  @typedoc "Project ownership supplied by the context."
  @type project_id :: Ecto.UUID.t() | nil
  @typedoc "Required stage name."
  @type name :: String.t() | nil
  @typedoc "Optional scope notes."
  @type description :: String.t() | nil
  @typedoc "Stable ordering within the project."
  @type position :: pos_integer() | nil
  @typedoc "Reported stage state; never physical progress."
  @type status :: :not_started | :in_progress | :blocked | :completed | :not_applicable
  @typedoc "Optional planned start date; never inferred from checkboxes."
  @type planned_start :: Date.t() | nil
  @typedoc "Optional planned end date; never inferred from checkboxes."
  @type planned_end :: Date.t() | nil
  @typedoc "Optional actual start date; never inferred from checkboxes."
  @type actual_start :: Date.t() | nil
  @typedoc "Optional actual end date; never inferred from checkboxes."
  @type actual_end :: Date.t() | nil
  @typedoc "Optimistic revision for concurrent changes."
  @type lock_version :: pos_integer()
  @typedoc "Task completion independent of dates."
  @type checklist :: [CasaEmDia.Planning.CheckItem.t()]
  @typedoc "Creation timestamp."
  @type inserted_at :: DateTime.t() | nil
  @typedoc "Last update timestamp."
  @type updated_at :: DateTime.t() | nil
  @typedoc "Validated stage data."
  @type t :: %__MODULE__{
          id: id(),
          project_id: project_id(),
          name: name(),
          description: description(),
          position: position(),
          status: status(),
          planned_start: planned_start(),
          planned_end: planned_end(),
          actual_start: actual_start(),
          actual_end: actual_end(),
          lock_version: lock_version(),
          checklist: checklist(),
          inserted_at: inserted_at(),
          updated_at: updated_at()
        }

  @doc "Validates stage data and each interval independently, allowing overlap with other stages."
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(stage, attrs) do
    stage
    |> cast(attrs, [
      :name,
      :description,
      :position,
      :status,
      :planned_start,
      :planned_end,
      :actual_start,
      :actual_end
    ])
    |> update_change(:name, &String.trim/1)
    |> validate_required([:project_id, :name, :position, :status])
    |> validate_length(:name, max: 120)
    |> validate_number(:position, greater_than: 0)
    |> cast_embed(:checklist)
    |> derive_status()
    |> CasaEmDia.Planning.Dates.validate(:planned_start, :planned_end)
    |> CasaEmDia.Planning.Dates.validate(:actual_start, :actual_end)
    |> unique_constraint(:position, name: :project_stages_project_position)
    |> foreign_key_constraint(:project_id)
    |> check_constraint(:position, name: :project_stages_position)
    |> check_constraint(:status, name: :project_stages_status)
    |> check_constraint(:planned_end, name: :project_stages_planned_dates)
    |> check_constraint(:actual_end, name: :project_stages_actual_dates)
    |> check_constraint(:checklist, name: :project_stages_checklist_array)
  end

  defp derive_status(%{valid?: true} = changeset) do
    stage = apply_changes(changeset)

    if stage.checklist == [] or stage.status in [:blocked, :not_applicable] do
      changeset
    else
      put_change(changeset, :status, progress(stage).status)
    end
  end

  defp derive_status(changeset), do: changeset

  @doc "Derives task progress; an empty checklist never implies completion."
  @spec progress(t()) :: %{
          checked: non_neg_integer(),
          total: non_neg_integer(),
          status: :not_started | :in_progress | :completed
        }
  def progress(stage) do
    checked = Enum.count(stage.checklist, & &1.checked)
    total = length(stage.checklist)

    status =
      cond do
        checked == 0 -> :not_started
        checked == total -> :completed
        true -> :in_progress
      end

    %{checked: checked, total: total, status: status}
  end
end
