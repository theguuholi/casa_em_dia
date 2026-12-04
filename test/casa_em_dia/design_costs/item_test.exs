defmodule CasaEmDia.DesignCosts.ItemTest do
  use ExUnit.Case, async: true
  alias CasaEmDia.DesignCosts.{Checklist, Item}

  describe "changeset/3 - campos opcionais" do
    test "optional agreement fields and supported checklist keys are cast independently" do
      assert Item.changeset(%Item{}, %{}, "architecture").valid?

      changeset =
        Item.changeset(
          %Item{},
          %{
            responsible: "Ana",
            due_on: "2026-12-20",
            contracted: "1500.50",
            notes: "Executivo",
            before: ["scope"],
            delivery: ["1"]
          },
          "architecture"
        )

      assert changeset.valid?
      assert changeset.changes.contracted == Money.new(150_050)
      assert changeset.changes.due_on == ~D[2026-12-20]
      assert changeset.changes.responsible == "Ana"
      assert changeset.changes.notes == "Executivo"
      assert changeset.changes.before == ["scope"]
      assert changeset.changes.delivery == ["1"]
      item = Ecto.Changeset.apply_changes(changeset)
      assert Ecto.embedded_load(Item, Ecto.embedded_dump(item, :json), :json) == item
    end
  end

  describe "changeset/3 - validações" do
    test "rejects invalid fields, out of range money and unknown checks" do
      for attrs <- [
            %{responsible: String.duplicate("x", 201)},
            %{notes: String.duplicate("x", 2001)},
            %{due_on: "bad"},
            %{before: ["other"]},
            %{delivery: ["5"]},
            %{contracted: "10,50"},
            %{contracted: "-1"},
            %{contracted: 2_147_483_648}
          ] do
        refute Item.changeset(%Item{}, attrs, "electrical").valid?
      end

      for amount <- [nil, "", "0.00", "21474836.47", "R$1,500.50"] do
        assert Item.changeset(%Item{}, %{"contracted" => amount}, "architecture").valid?
      end

      assert Item.changeset(
               %Item{},
               %{responsible: String.duplicate("x", 200), notes: String.duplicate("x", 2000)},
               "architecture"
             ).valid?
    end
  end

  describe "progress/2 - conclusão por entregas" do
    test "completion depends on every applicable delivery, never on payment or contracting" do
      for key <- ~w(architecture structural electrical plumbing coordination approvals) do
        tasks = Checklist.delivery(key)

        pending =
          Checklist.progress(key, %Item{
            contracted: Money.new(1000),
            before: Enum.map(Checklist.before(), & &1.key)
          })

        refute pending.complete?
        assert pending.count == 0
        assert pending.next.key == "1"
        done = Checklist.progress(key, %Item{delivery: Enum.map(tasks, & &1.key)})
        assert done.complete?
        assert done.next == nil
        assert done.count == length(tasks)
      end

      assert_raise KeyError, fn -> Checklist.delivery("unknown") end
    end
  end
end
