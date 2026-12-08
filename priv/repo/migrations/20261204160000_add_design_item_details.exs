defmodule CasaEmDia.Repo.Migrations.AddDesignItemDetails do
  use Ecto.Migration

  def change do
    alter table(:projects) do
      add :design_items, :map, default: %{}, null: false
    end
  end
end
