defmodule CasaEmDia.Projects.ProjectTest do
  use CasaEmDia.DataCase, async: true

  import CasaEmDia.AccountsFixtures
  import CasaEmDia.GeographyFixtures
  import CasaEmDia.ProjectsFixtures

  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Accounts.User
  alias CasaEmDia.Geography.City
  alias CasaEmDia.Projects
  alias CasaEmDia.Projects.Project

  setup do
    geography_fixture()
    :ok
  end

  test "normalizes text and rejects protected input" do
    changeset =
      Project.changeset(
        %Project{},
        project_attributes(%{
          name: " Casa ",
          address: "  Rua   UM, 1  ",
          address_key: "fake",
          owner_id: Ecto.UUID.generate()
        })
      )

    assert changeset.valid?
    assert changeset.changes.name == "Casa"
    assert changeset.changes.address == "Rua   UM, 1"
    assert changeset.changes.address_key == "rua um, 1"
    refute Map.has_key?(changeset.changes, :owner_id)
  end

  test "requires every field but accepts false financing approval" do
    for field <- [
          :name,
          :address,
          :state_id,
          :city_ibge_code,
          :financing_approved,
          :target_months,
          :current_residents,
          :future_residents,
          :construction_standard
        ] do
      changeset = Project.changeset(%Project{}, project_attributes(%{field => nil}))
      assert "can't be blank" in Map.fetch!(errors_on(changeset), field)
    end

    assert Project.changeset(%Project{}, project_attributes(%{financing_approved: false})).valid?
  end

  test "bounds lengths and positive integers and validates state/city pairing" do
    for {field, value} <- [
          name: "x",
          name: String.duplicate("x", 121),
          address: "x",
          address: String.duplicate("x", 301),
          target_months: 0,
          current_residents: -1,
          future_residents: 0,
          target_months: 2_147_483_648
        ] do
      refute Project.changeset(%Project{}, project_attributes(%{field => value})).valid?
    end

    assert Project.changeset(
             %Project{},
             project_attributes(%{
               name: String.duplicate("x", 120),
               address: String.duplicate("x", 300),
               target_months: 1,
               current_residents: 1,
               future_residents: 1
             })
           ).valid?

    for attrs <- [%{city_ibge_code: 3_106_200}, %{state_id: 99}, %{city_ibge_code: 9_999_999}] do
      assert "selecione uma cidade do estado informado" in errors_on(
               Project.changeset(%Project{}, project_attributes(attrs))
             ).city_ibge_code
    end

    refute Project.changeset(
             %Project{},
             project_attributes(%{city_ibge_code: "invalid", construction_standard: "luxury"})
           ).valid?
  end

  test "enum values persist as strings and load as atoms" do
    user = user_fixture()

    for standard <- [:low, :normal, :high] do
      project = project_fixture(user, %{construction_standard: standard})

      assert Projects.get_project!(Scope.for_user(user), project.id).construction_standard ==
               standard

      assert %{rows: [[value]]} =
               Repo.query!("SELECT construction_standard FROM projects WHERE id = $1", [
                 Ecto.UUID.dump!(project.id)
               ])

      assert value == Atom.to_string(standard)
    end
  end

  test "declares integer city and UUID ownership associations" do
    assert Project.__schema__(:association, :city).related == City
    assert Project.__schema__(:association, :owner).related == User
    assert Project.__schema__(:association, :program).related == CasaEmDia.Programs.Program
    assert Project.__schema__(:association, :land).related == CasaEmDia.Lands.ProjectLand
    assert Project.__schema__(:association, :land).owner_key == :id
    assert Project.__schema__(:association, :land).related_key == :project_id
    assert Project.__schema__(:association, :program).owner_key == :id
    assert Project.__schema__(:association, :program).related_key == :project_id
    assert Project.__schema__(:type, :city_ibge_code) == :integer
    assert Project.__schema__(:type, :owner_id) == :binary_id
    assert %Project{}.financing_approved == false
  end

  test "database rejects invalid numeric values, missing fields and foreign keys" do
    project = project_fixture(user_fixture())

    for clause <- [
          "target_months = 0",
          "current_residents = 0",
          "future_residents = -1",
          "name = NULL",
          "city_ibge_code = 9999999",
          "owner_id = '00000000-0000-0000-0000-000000000000'"
        ] do
      assert_raise Postgrex.Error, fn ->
        Repo.query!("UPDATE projects SET #{clause} WHERE id = $1", [Ecto.UUID.dump!(project.id)],
          mode: :savepoint
        )
      end
    end

    changeset = Project.changeset(%Project{owner_id: Ecto.UUID.generate()}, project_attributes())
    assert {:error, failed} = Repo.insert(changeset, mode: :savepoint)
    assert "does not exist" in errors_on(failed).owner_id
  end
end
