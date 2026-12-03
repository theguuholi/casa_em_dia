defmodule CasaEmDia.Repo.Migrations.CreateProjectPlanning do
  use Ecto.Migration

  def change do
    schema_name = prefix() || repo().config()[:migration_default_prefix] || "public"
    schema = "\"" <> String.replace(schema_name, "\"", "\"\"") <> "\""

    create table(:project_schedules, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :project_id, references(:projects, type: :binary_id, on_delete: :delete_all),
        null: false

      add :planned_start, :date
      add :planned_end, :date
      add :margin_percent, :integer, null: false, default: 15
      add :template_version, :integer, null: false, default: 0
      timestamps(type: :utc_datetime)
    end

    create unique_index(:project_schedules, [:project_id])

    create constraint(:project_schedules, :project_schedules_margin,
             check: "margin_percent BETWEEN 0 AND 100"
           )

    create constraint(:project_schedules, :project_schedules_dates,
             check: "planned_end >= planned_start"
           )

    create table(:project_stages, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :project_id, references(:projects, type: :binary_id, on_delete: :delete_all),
        null: false

      add :name, :string, null: false
      add :description, :text
      add :position, :integer, null: false
      add :status, :string, null: false, default: "not_started"
      add :planned_start, :date
      add :planned_end, :date
      add :actual_start, :date
      add :actual_end, :date
      add :checklist, :map, null: false, default: fragment("'[]'::jsonb")
      add :lock_version, :integer, null: false, default: 1
      timestamps(type: :utc_datetime)
    end

    create unique_index(:project_stages, [:id, :project_id])

    execute "ALTER TABLE #{schema}.project_stages ADD CONSTRAINT project_stages_project_position UNIQUE (project_id, position) DEFERRABLE INITIALLY IMMEDIATE",
            "ALTER TABLE #{schema}.project_stages DROP CONSTRAINT project_stages_project_position"

    create constraint(:project_stages, :project_stages_position, check: "position > 0")

    create constraint(:project_stages, :project_stages_status,
             check:
               "status IN ('not_started','in_progress','blocked','completed','not_applicable')"
           )

    create constraint(:project_stages, :project_stages_planned_dates,
             check: "planned_end >= planned_start"
           )

    create constraint(:project_stages, :project_stages_actual_dates,
             check: "actual_end >= actual_start"
           )

    create constraint(:project_stages, :project_stages_checklist_array,
             check: "jsonb_typeof(checklist) = 'array'"
           )

    create table(:stage_dependencies, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :project_id, references(:projects, type: :binary_id, on_delete: :delete_all),
        null: false

      add :predecessor_id, :binary_id, null: false
      add :successor_id, :binary_id, null: false
      add :kind, :string, null: false, default: "finish_to_start"
      timestamps(type: :utc_datetime)
    end

    create index(:stage_dependencies, [:project_id])
    create unique_index(:stage_dependencies, [:predecessor_id, :successor_id])

    create constraint(:stage_dependencies, :stage_dependencies_distinct,
             check: "predecessor_id <> successor_id"
           )

    create constraint(:stage_dependencies, :stage_dependencies_kind,
             check: "kind IN ('finish_to_start','start_to_start')"
           )

    for endpoint <- [:predecessor, :successor] do
      execute "ALTER TABLE #{schema}.stage_dependencies ADD CONSTRAINT stage_dependencies_#{endpoint}_project_fkey FOREIGN KEY (#{endpoint}_id, project_id) REFERENCES #{schema}.project_stages(id, project_id) ON DELETE CASCADE",
              "ALTER TABLE #{schema}.stage_dependencies DROP CONSTRAINT stage_dependencies_#{endpoint}_project_fkey"
    end
  end
end
