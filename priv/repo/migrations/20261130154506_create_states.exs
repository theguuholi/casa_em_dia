defmodule CasaEmDia.Repo.Migrations.CreateStates do
  use Ecto.Migration

  def change do
    create table(:states, primary_key: false) do
      add :id, :integer, primary_key: true
      add :name, :string, null: false
      add :abbreviation, :string, size: 2, null: false
    end

    create unique_index(:states, [:abbreviation])
  end
end
