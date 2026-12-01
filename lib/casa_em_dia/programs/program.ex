defmodule CasaEmDia.Programs.Program do
  @moduledoc """
  Project-owned spatial program. Stores typed embedded rooms and a construction
  typology; totals are derived, never independently editable. Optimistic locking
  prevents autosave in an old tab from replacing newer decisions.
  """
  use Ecto.Schema
  import Ecto.Changeset
  alias CasaEmDia.Programs.Room
  alias CasaEmDia.Projects.Project

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "project_programs" do
    field :typology, Ecto.Enum,
      values: [:integrated, :traditional, :two_storey],
      default: :integrated

    field :lock_version, :integer, default: 1
    embeds_many :rooms, Room, on_replace: :delete
    belongs_to :project, Project
    timestamps(type: :utc_datetime)
  end

  @typedoc "Program UUID, nil before first save."
  @type id :: Ecto.UUID.t() | nil
  @typedoc "Owning project UUID, assigned through the scoped context."
  @type project_id :: Ecto.UUID.t() | nil
  @typedoc "Owning project when preloaded."
  @type project :: Project.t() | Ecto.Association.NotLoaded.t() | nil
  @typedoc "Construction layout selecting the spatial efficiency factor."
  @type typology :: :integrated | :traditional | :two_storey
  @typedoc "Ordered list of rooms chosen by the owner."
  @type rooms :: [Room.t()]
  @typedoc "Optimistic lock revision incremented on save."
  @type lock_version :: pos_integer()
  @typedoc "Creation timestamp, nil on an unsaved program."
  @type inserted_at :: DateTime.t() | nil
  @typedoc "Last save timestamp, nil on an unsaved program."
  @type updated_at :: DateTime.t() | nil
  @typedoc "Spatial program with derived totals owned by one project."
  @type t :: %__MODULE__{
          id: id(),
          project_id: project_id(),
          project: project(),
          typology: typology(),
          rooms: rooms(),
          lock_version: lock_version(),
          inserted_at: inserted_at(),
          updated_at: updated_at()
        }

  @doc "Casts only editable fields and translates database constraints into form errors."
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(program, attrs) do
    program
    |> cast(attrs, [:typology],
      empty_values: [],
      message: fn _field, _meta -> "selecione um tipo de construção válido" end
    )
    |> validate_required([:typology], message: "selecione o tipo de construção")
    |> cast_embed(:rooms)
    |> unique_constraint(:project_id,
      message: "outro salvamento foi realizado; recarregue a página"
    )
    |> foreign_key_constraint(:project_id)
    |> check_constraint(:typology, name: :project_programs_valid_typology)
    |> check_constraint(:rooms, name: :project_programs_rooms_array)
  end
end
