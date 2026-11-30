defmodule CasaEmDia.Repo.Migrations.CreateProjects do
  use Ecto.Migration

  def change do
    create table(:projects, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string, size: 120, null: false
      add :address, :string, size: 300, null: false
      add :address_key, :string, size: 300, null: false
      add :city_ibge_code, references(:cities, type: :integer, on_delete: :restrict), null: false
      add :financing_approved, :boolean, default: false, null: false
      add :target_months, :integer, null: false
      add :current_residents, :integer, null: false
      add :future_residents, :integer, null: false
      add :construction_standard, :string, null: false
      add :owner_id, references(:users, type: :binary_id, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:projects, [:owner_id, :city_ibge_code, :address_key])
    create index(:projects, [:city_ibge_code])
    create constraint(:projects, :projects_positive_months, check: "target_months > 0")

    create constraint(:projects, :projects_positive_current_residents,
             check: "current_residents > 0"
           )

    create constraint(:projects, :projects_positive_future_residents,
             check: "future_residents > 0"
           )
  end
end
