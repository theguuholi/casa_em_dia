defmodule CasaEmDia.Repo.Migrations.SimplifyProjectPlanning do
  use Ecto.Migration

  def up do
    schema = quoted_schema()
    rename table(:project_schedules), :planned_start, to: :start_date

    alter table(:project_schedules) do
      add :template_applied_at, :utc_datetime
    end

    flush()

    execute "UPDATE #{schema}.project_schedules SET template_applied_at = updated_at WHERE template_version > 0"

    drop constraint(:project_schedules, :project_schedules_dates)

    alter table(:project_schedules) do
      remove :planned_end
      remove :template_version
    end

    alter table(:project_stages) do
      add :condition, :string, null: false, default: "active"
    end

    flush()

    execute "UPDATE #{schema}.project_stages SET condition = status WHERE status IN ('blocked', 'not_applicable')"

    drop constraint(:project_stages, :project_stages_status)

    alter table(:project_stages) do
      remove :status
    end

    create constraint(:project_stages, :project_stages_condition,
             check: "condition IN ('active', 'blocked', 'not_applicable')"
           )
  end

  def down do
    schema = quoted_schema()

    alter table(:project_stages) do
      add :status, :string, null: false, default: "not_started"
    end

    flush()

    execute """
    UPDATE #{schema}.project_stages s SET status = CASE
      WHEN condition <> 'active' THEN condition
      WHEN jsonb_array_length(checklist) = 0 THEN 'not_started'
      WHEN NOT EXISTS (SELECT 1 FROM jsonb_array_elements(s.checklist) item WHERE COALESCE((item->>'checked')::boolean, false) = false) THEN 'completed'
      WHEN EXISTS (SELECT 1 FROM jsonb_array_elements(s.checklist) item WHERE (item->>'checked')::boolean = true) THEN 'in_progress'
      ELSE 'not_started' END
    """

    drop constraint(:project_stages, :project_stages_condition)

    alter table(:project_stages) do
      remove :condition
    end

    create constraint(:project_stages, :project_stages_status,
             check:
               "status IN ('not_started','in_progress','blocked','completed','not_applicable')"
           )

    rename table(:project_schedules), :start_date, to: :planned_start

    alter table(:project_schedules) do
      add :planned_end, :date
      add :template_version, :integer, null: false, default: 0
    end

    flush()

    execute "UPDATE #{schema}.project_schedules SET template_version = 1 WHERE template_applied_at IS NOT NULL"

    alter table(:project_schedules) do
      remove :template_applied_at
    end

    create constraint(:project_schedules, :project_schedules_dates,
             check: "planned_end >= planned_start"
           )
  end

  defp quoted_schema do
    name = prefix() || repo().config()[:migration_default_prefix] || "public"
    "\"" <> String.replace(name, "\"", "\"\"") <> "\""
  end
end
