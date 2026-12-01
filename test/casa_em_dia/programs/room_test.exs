defmodule CasaEmDia.Programs.RoomTest do
  use CasaEmDia.DataCase, async: true
  alias CasaEmDia.Programs.Room

  test "keeps the draft UUID stable through validation" do
    id = Ecto.UUID.generate()
    changeset = Room.changeset(struct(Room), %{"id" => id, "name" => ""})
    assert Ecto.Changeset.get_field(changeset, :id) == id
  end

  test "accepts custom names and optional fields, normalizing zero and decimal comma" do
    changeset = Room.changeset(struct(Room), %{name: "  Ateliê  ", area: "12,5", frequency: 7})
    assert changeset.valid?
    assert changeset.changes.name == "Ateliê"
    assert Decimal.equal?(changeset.changes.area, "12.5")
    assert Room.changeset(struct(Room), %{name: "Quarto", area: 0}).valid?
    assert Room.changeset(struct(Room), %{name: "Quarto"}).valid?
  end

  test "rejects invalid name, priority, area and weekly frequency" do
    for attrs <- [
          %{name: " "},
          %{name: String.duplicate("a", 81)},
          %{priority: "other"},
          %{area: "abc"},
          %{area: -1},
          %{frequency: -1},
          %{frequency: 8},
          %{frequency: "1.5"}
        ] do
      refute Room.changeset(struct(Room), Map.merge(%{name: "Quarto"}, attrs)).valid?
    end

    assert Room.changeset(struct(Room), %{name: "Quarto", frequency: 0}).valid?
  end
end
