defmodule CasaEmDia.Repo.Migrations.ConvertLandAmountsToCents do
  use Ecto.Migration

  @amounts ~w(asking_price market_reference_price infrastructure_estimate construction_base_estimate)

  def up do
    table = table_name()
    fractions = Enum.map_join(@amounts, " OR ", &"#{&1} != round(#{&1}, 2)")

    execute """
    DO $$ BEGIN
      IF EXISTS (SELECT 1 FROM #{table} WHERE #{fractions}) THEN
        RAISE EXCEPTION 'Land amounts contain fractions of a cent; resolve them before migrating';
      END IF;
    END $$
    """

    execute "ALTER TABLE #{table} DROP CONSTRAINT project_lands_valid_numbers"

    for field <- @amounts do
      execute "ALTER TABLE #{table} ALTER COLUMN #{field} TYPE bigint USING (#{field} * 100)::bigint"
    end

    add_constraint(table, 99_999_999_999_900)
  end

  def down do
    table = table_name()
    execute "ALTER TABLE #{table} DROP CONSTRAINT project_lands_valid_numbers"

    for field <- @amounts do
      execute "ALTER TABLE #{table} ALTER COLUMN #{field} TYPE numeric(18,4) USING (#{field}::numeric / 100)"
    end

    add_constraint(table, 999_999_999_999)
  end

  defp table_name, do: ~s("#{prefix() || "public"}"."project_lands")

  defp add_constraint(table, maximum) do
    amounts =
      Enum.map_join(@amounts, " AND ", &"(#{&1} IS NULL OR #{&1} BETWEEN 0 AND #{maximum})")

    execute """
    ALTER TABLE #{table} ADD CONSTRAINT project_lands_valid_numbers CHECK (
      area_m2 > 0 AND area_m2 <= 1000000000 AND
      (slope_percent IS NULL OR slope_percent BETWEEN 0 AND 1000) AND
      (containment_rate IS NULL OR containment_rate BETWEEN 0 AND 100) AND #{amounts})
    """
  end
end
