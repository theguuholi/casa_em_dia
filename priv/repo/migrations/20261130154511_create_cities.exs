defmodule CasaEmDia.Repo.Migrations.CreateCities do
  use Ecto.Migration

  def change do
    create table(:cities, primary_key: false) do
      add :id, :integer, primary_key: true
      add :name, :string, null: false
      add :search_name, :string, null: false
      add :state_id, references(:states, type: :integer, on_delete: :restrict), null: false
    end

    create index(:cities, [:state_id, :search_name])
  end
end
