defmodule CasaEmDia.DesignCosts.ExpenseTest do
  use CasaEmDia.DataCase, async: true
  alias CasaEmDia.DesignCosts.Expense

  describe "changeset/2 - formato monetário" do
    test "rejeita formatos ambíguos antes de permitir registrar valores" do
      attrs = %{
        item: "architecture",
        amount: "10.50",
        paid_on: "2026-12-04",
        description: "Parcela"
      }

      for amount <- ["10,50", "1.234,56", "12oops34", "1e3", "10.001", "1,050.00"] do
        changeset = Expense.changeset(%Expense{}, %{attrs | amount: amount})
        refute changeset.valid?
        assert changeset.errors[:amount]
      end

      assert Expense.changeset(%Expense{}, attrs).changes.amount == Money.new(1050)

      assert Expense.changeset(%Expense{}, %{attrs | amount: "R$1,050.00"}).changes.amount ==
               Money.new(105_000)
    end
  end

  describe "changeset/2 - campos e limites" do
    test "campos obrigatórios, moeda, limites e normalização" do
      attrs = %{
        item: "architecture",
        amount: "0.01",
        paid_on: "2026-12-04",
        description: " Entrada "
      }

      changeset = Expense.changeset(%Expense{}, attrs)
      assert changeset.valid?
      assert changeset.changes.description == "Entrada"
      assert changeset.changes.amount == Money.new(1)
      assert changeset.changes.item == :architecture
      assert changeset.changes.paid_on == ~D[2026-12-04]
      assert Expense.changeset(%Expense{}, %{attrs | amount: "21474836.47"}).valid?

      for field <- [:item, :amount, :paid_on, :description] do
        refute Expense.changeset(%Expense{}, Map.put(attrs, field, nil)).valid?
      end

      for {field, value} <- [
            amount: "-1",
            amount: "0",
            amount: "21474836.48",
            amount: "invalid",
            item: "unknown",
            paid_on: "invalid",
            description: "   ",
            description: String.duplicate("a", 1001)
          ] do
        refute Expense.changeset(%Expense{}, Map.put(attrs, field, value)).valid?
      end

      assert Expense.changeset(%Expense{}, %{attrs | description: String.duplicate("a", 1000)}).valid?

      changeset =
        Expense.changeset(
          %Expense{},
          Map.merge(attrs, %{id: Ecto.UUID.generate(), project_id: Ecto.UUID.generate()})
        )

      refute Map.has_key?(changeset.changes, :project_id)
      refute Map.has_key?(changeset.changes, :id)
      assert Expense.__schema__(:association, :project).related == CasaEmDia.Projects.Project
    end
  end
end
