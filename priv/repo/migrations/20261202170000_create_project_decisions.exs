defmodule CasaEmDia.Repo.Migrations.CreateProjectDecisions do
  use Ecto.Migration

  def change do
    create table(:project_decisions, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :project_id, references(:projects, type: :binary_id, on_delete: :delete_all),
        null: false

      add :ready_price, :integer
      add :monthly_rent, :integer
      add :property_condition, :string
      add :tolerance, :string
      add :management_time, :boolean
      add :has_land, :boolean
      add :has_property, :boolean
      add :lock_version, :integer, null: false, default: 1
      timestamps(type: :utc_datetime)
    end

    create unique_index(:project_decisions, [:project_id])

    create constraint(:project_decisions, :project_decisions_valid_amounts,
             check:
               "(ready_price IS NULL OR ready_price >= 0) AND (monthly_rent IS NULL OR monthly_rent >= 0)"
           )

    create constraint(:project_decisions, :project_decisions_valid_condition,
             check:
               "property_condition IS NULL OR property_condition IN ('good', 'regular', 'poor')"
           )

    create constraint(:project_decisions, :project_decisions_valid_tolerance,
             check: "tolerance IS NULL OR tolerance IN ('low', 'medium', 'high')"
           )
  end
end
