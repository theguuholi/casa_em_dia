defmodule CasaEmDia.Repo.Migrations.AddDesignExpenseLockVersion do
  use Ecto.Migration

  def change do
    alter table(:project_design_expenses) do
      add :lock_version, :integer, null: false, default: 1
    end
  end
end
