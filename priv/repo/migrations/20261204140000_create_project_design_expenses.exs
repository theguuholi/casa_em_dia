defmodule CasaEmDia.Repo.Migrations.CreateProjectDesignExpenses do
  use Ecto.Migration

  def change do
    create table(:project_design_expenses, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :project_id, references(:projects, type: :binary_id, on_delete: :delete_all),
        null: false

      add :item, :string, null: false
      add :amount, :integer, null: false
      add :paid_on, :date, null: false
      add :description, :text, null: false
      timestamps(type: :utc_datetime)
    end

    create index(:project_design_expenses, [:project_id, :item, :paid_on])

    create constraint(:project_design_expenses, :design_expenses_positive_amount,
             check: "amount > 0 AND amount <= 2147483647"
           )

    create constraint(:project_design_expenses, :design_expenses_valid_item,
             check:
               "item IN ('architecture', 'structural', 'electrical', 'plumbing', 'coordination', 'approvals')"
           )

    create constraint(:project_design_expenses, :design_expenses_description,
             check: "char_length(btrim(description)) BETWEEN 1 AND 1000"
           )
  end
end
