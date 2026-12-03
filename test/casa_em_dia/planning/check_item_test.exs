defmodule CasaEmDia.Planning.CheckItemTest do
  use CasaEmDia.DataCase, async: true
  alias CasaEmDia.Planning.CheckItem

  test "validates labels and explicit boolean completion" do
    changeset = CheckItem.changeset(%CheckItem{}, %{label: "  Executivo  "})
    assert changeset.valid?
    assert changeset.changes.label == "Executivo"
    refute Ecto.Changeset.apply_changes(changeset).checked
    assert CheckItem.changeset(%CheckItem{}, %{label: "Item", checked: true}).valid?

    for attrs <- [
          %{},
          %{label: " "},
          %{label: String.duplicate("x", 201)},
          %{label: "X", checked: nil},
          %{label: "X", checked: "bad"}
        ] do
      refute CheckItem.changeset(%CheckItem{}, attrs).valid?
    end
  end
end
