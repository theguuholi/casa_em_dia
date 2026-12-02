defmodule CasaEmDia.Repo.Migrations.CreateProjectPrograms do
  use Ecto.Migration

  def change do
    create table(:project_programs, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :project_id, references(:projects, type: :binary_id, on_delete: :delete_all),
        null: false

      add :typology, :string, null: false, default: "integrated"
      add :rooms, :map, null: false, default: fragment("'[]'::jsonb")
      add :lock_version, :integer, null: false, default: 1
      timestamps(type: :utc_datetime)
    end

    create unique_index(:project_programs, [:project_id])

    create constraint(:project_programs, :project_programs_valid_typology,
             check: "typology IN ('integrated', 'traditional', 'two_storey')"
           )

    create constraint(:project_programs, :project_programs_rooms_array,
             check: "jsonb_typeof(rooms) = 'array'"
           )
  end
end
