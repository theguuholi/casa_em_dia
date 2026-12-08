defmodule CasaEmDia.Repo.Migrations.AddBudgetBasisAndLandAcquisition do
  use Ecto.Migration

  def change do
    alter table(:project_budgets) do
      add :calculation_mode, :string, null: false, default: "reference"
      add :custom_amount, :integer
      add :custom_unit_amount, :integer
      add :reserve_override, :decimal, precision: 8, scale: 4
    end

    create constraint(:project_budgets, :project_budgets_valid_basis,
             check:
               "calculation_mode IN ('reference', 'per_m2', 'total') AND (custom_amount IS NULL OR custom_amount > 0) AND (custom_unit_amount IS NULL OR custom_unit_amount > 0) AND (calculation_mode != 'total' OR custom_amount IS NOT NULL) AND (calculation_mode != 'per_m2' OR custom_unit_amount IS NOT NULL) AND (reserve_override IS NULL OR reserve_override BETWEEN 0 AND 100)"
           )

    alter table(:project_lands) do
      add :acquisition_status, :string, null: false, default: "unknown"
      add :outstanding_balance, :integer
    end

    create constraint(:project_lands, :project_lands_valid_acquisition,
             check:
               "acquisition_status IN ('unknown', 'to_buy', 'paying', 'paid') AND (outstanding_balance IS NULL OR outstanding_balance >= 0) AND (acquisition_status != 'paying' OR outstanding_balance IS NOT NULL) AND (acquisition_status != 'to_buy' OR asking_price IS NOT NULL)"
           )
  end
end
