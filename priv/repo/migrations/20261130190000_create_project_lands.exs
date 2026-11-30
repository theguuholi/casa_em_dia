defmodule CasaEmDia.Repo.Migrations.CreateProjectLands do
  use Ecto.Migration

  def change do
    create table(:project_lands, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :project_id, references(:projects, type: :binary_id, on_delete: :delete_all),
        null: false

      add :asking_price, :decimal, precision: 18, scale: 4
      add :market_reference_price, :decimal, precision: 18, scale: 4
      add :market_reference_date, :date
      add :market_reference_source, :string, size: 300
      add :area_m2, :decimal, precision: 18, scale: 4, null: false
      add :slope_percent, :decimal, precision: 10, scale: 4
      add :property_type, :string, default: "unknown", null: false
      add :solar_orientation, :string, default: "unknown", null: false
      add :water_availability, :string, default: "unknown", null: false
      add :sewage_availability, :string, default: "unknown", null: false
      add :individual_registration, :string, default: "unknown", null: false
      add :infrastructure_estimate, :decimal, precision: 18, scale: 4
      add :construction_base_estimate, :decimal, precision: 18, scale: 4
      add :containment_rate, :decimal, precision: 10, scale: 4
      add :notes, :text
      add :analysis_version, :string, default: "v1", null: false
      timestamps(type: :utc_datetime)
    end

    create unique_index(:project_lands, [:project_id])

    create constraint(:project_lands, :project_lands_valid_numbers,
             check:
               "area_m2 > 0 AND area_m2 <= 1000000000 AND (slope_percent IS NULL OR slope_percent BETWEEN 0 AND 1000) AND (containment_rate IS NULL OR containment_rate BETWEEN 0 AND 100) AND (asking_price IS NULL OR asking_price BETWEEN 0 AND 999999999999) AND (market_reference_price IS NULL OR market_reference_price BETWEEN 0 AND 999999999999) AND (infrastructure_estimate IS NULL OR infrastructure_estimate BETWEEN 0 AND 999999999999) AND (construction_base_estimate IS NULL OR construction_base_estimate BETWEEN 0 AND 999999999999)"
           )

    create table(:land_checks, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :project_land_id, references(:project_lands, type: :binary_id, on_delete: :delete_all),
        null: false

      add :key, :string, null: false
      add :answer, :string, default: "pending", null: false
      add :notes, :text
      add :answered_by_id, references(:users, type: :binary_id, on_delete: :nilify_all)
      add :answered_at, :utc_datetime
      timestamps(type: :utc_datetime)
    end

    create unique_index(:land_checks, [:project_land_id, :key])
    create index(:land_checks, [:answered_by_id])
  end
end
