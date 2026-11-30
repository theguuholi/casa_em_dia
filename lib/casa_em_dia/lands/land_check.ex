defmodule CasaEmDia.Lands.LandCheck do
  @moduledoc "A user-recorded documentary check. Answers carry actor/time metadata and never certify the land's safety."
  use Ecto.Schema
  import Ecto.Changeset

  @keys [
    :subdivision_approval,
    :urban_parameters,
    :environmental_restrictions,
    :seller_records,
    :closing_costs,
    :condominium_rules
  ]
  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "land_checks" do
    field :project_land_id, :binary_id
    field :key, Ecto.Enum, values: @keys
    field :answer, Ecto.Enum, values: [:pending, :yes, :no, :not_applicable], default: :pending
    field :notes, :string
    field :answered_by_id, :binary_id
    field :answered_at, :utc_datetime
    timestamps(type: :utc_datetime)
  end

  @typedoc "Check UUID, absent before insertion."
  @type id :: Ecto.UUID.t() | nil
  @typedoc "Dossier owning the check."
  @type project_land_id :: Ecto.UUID.t() | nil
  @typedoc "Stable documentary question key."
  @type key ::
          :subdivision_approval
          | :urban_parameters
          | :environmental_restrictions
          | :seller_records
          | :closing_costs
          | :condominium_rules
          | nil
  @typedoc "Recorded response, defaulting to pending."
  @type answer :: :pending | :yes | :no | :not_applicable
  @typedoc "User's evidence reference or observation."
  @type notes :: String.t() | nil
  @typedoc "Trusted actor who last changed the response or note."
  @type answered_by_id :: Ecto.UUID.t() | nil
  @typedoc "Time the response or note last changed."
  @type answered_at :: DateTime.t() | nil
  @typedoc "Creation time."
  @type inserted_at :: DateTime.t() | nil
  @typedoc "Update time."
  @type updated_at :: DateTime.t() | nil
  @typedoc "Persisted or newly built documentary check."
  @type t :: %__MODULE__{
          id: id(),
          project_land_id: project_land_id(),
          key: key(),
          answer: answer(),
          notes: notes(),
          answered_by_id: answered_by_id(),
          answered_at: answered_at(),
          inserted_at: inserted_at(),
          updated_at: updated_at()
        }

  @doc "Returns the fixed checklist identifiers in display order."
  @spec keys() :: [key()]
  def keys, do: @keys

  @doc "Validates responses and stamps changed fields with trusted actor metadata. Existing question keys cannot change."
  @spec changeset(t(), map(), Ecto.UUID.t()) :: Ecto.Changeset.t()
  def changeset(check, attrs, actor_id) do
    fields = if check.key, do: [:answer, :notes], else: [:key, :answer, :notes]

    check
    |> cast(attrs, fields)
    |> validate_required([:key, :answer])
    |> validate_length(:notes, max: 2_000)
    |> stamp_actor(actor_id)
    |> foreign_key_constraint(:project_land_id)
    |> foreign_key_constraint(:answered_by_id)
    |> unique_constraint([:project_land_id, :key])
  end

  defp stamp_actor(changeset, actor_id) do
    if Map.has_key?(changeset.changes, :answer) or Map.has_key?(changeset.changes, :notes) do
      changeset
      |> put_change(:answered_by_id, actor_id)
      |> put_change(:answered_at, DateTime.utc_now() |> DateTime.truncate(:second))
    else
      changeset
    end
  end
end
