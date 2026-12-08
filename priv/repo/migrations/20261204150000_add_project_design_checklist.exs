defmodule CasaEmDia.Repo.Migrations.AddProjectDesignChecklist do
  use Ecto.Migration

  def change do
    alter table(:projects) do
      add :design_checked_items, {:array, :string}, default: [], null: false
    end
  end
end
