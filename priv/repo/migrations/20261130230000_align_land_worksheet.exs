defmodule CasaEmDia.Repo.Migrations.AlignLandWorksheet do
  use Ecto.Migration

  def up do
    alter table(:project_lands) do
      add :network_available, :string, null: false, default: "unknown"
      add :worksheet_property_type, :string, null: false, default: "unknown"
      add :worksheet_solar_orientation, :string, null: false, default: "unknown"
    end

    alter table(:land_checks) do
      add :worksheet_answer, :string, null: false, default: "pending"
    end

    # Preserve legacy columns for rollback; never reinterpret a checked document
    # as an affirmative answer to the worksheet's more specific question.
    execute """
    UPDATE "#{prefix() || "public"}"."project_lands" SET
      network_available = CASE
        WHEN water_availability = 'available' AND sewage_availability = 'available' THEN 'yes'
        WHEN water_availability = 'unavailable' OR sewage_availability = 'unavailable' THEN 'no'
        ELSE 'unknown' END,
      worksheet_property_type = CASE WHEN property_type = 'condominium' THEN 'condominium' ELSE 'unknown' END,
      worksheet_solar_orientation = CASE WHEN solar_orientation IN ('north', 'south', 'east', 'west') THEN solar_orientation ELSE 'unknown' END
    """
  end

  def down do
    alter table(:land_checks), do: remove(:worksheet_answer)

    alter table(:project_lands) do
      remove :network_available
      remove :worksheet_property_type
      remove :worksheet_solar_orientation
    end
  end
end
