defmodule CasaEmDia.Repo.Migrations.CreateProjectBudgets do
  use Ecto.Migration

  def change do
    alter table(:projects), do: add(:available_capital, :integer)

    create constraint(:projects, :projects_valid_capital,
             check: "available_capital IS NULL OR available_capital >= 0"
           )

    create table(:project_budgets, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :project_id, references(:projects, type: :binary_id, on_delete: :delete_all),
        null: false

      add :fee_per_m2, :integer, null: false, default: 8000
      add :foundation_percent, :decimal, precision: 7, scale: 4, null: false, default: 6
      add :legal_percent, :decimal, precision: 7, scale: 4, null: false, default: 4
      add :work_type, :string, null: false, default: "new_construction"
      add :property_age, :string, null: false, default: "not_applicable"
      add :lock_version, :integer, null: false, default: 1
      timestamps(type: :utc_datetime)
    end

    create unique_index(:project_budgets, [:project_id])

    create constraint(:project_budgets, :project_budgets_valid_numbers,
             check:
               "fee_per_m2 >= 0 AND foundation_percent BETWEEN 0 AND 100 AND legal_percent BETWEEN 0 AND 100"
           )

    create constraint(:project_budgets, :project_budgets_valid_work_type,
             check: "work_type IN ('new_construction', 'renovation')"
           )

    create constraint(:project_budgets, :project_budgets_valid_age,
             check: "property_age IN ('not_applicable', 'up_to_20', 'over_20')"
           )
  end
end
