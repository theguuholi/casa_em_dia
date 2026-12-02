defmodule CasaEmDia.ProgramsTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Programs
  alias CasaEmDia.Programs.Program
  alias CasaEmDia.Programs.Room

  test "calculates exact totals for each typology, ignoring blank and zero areas" do
    rooms = [
      %Room{name: "Quarto", area: Decimal.new("100")},
      %Room{name: "Varanda", priority: :wish, area: Decimal.new("40")},
      %Room{name: "Closet", area: Decimal.new(0)},
      %Room{name: "Escritório"}
    ]

    for {typology, expected} <- [integrated: "161,0", traditional: "182,0", two_storey: "203,0"] do
      summary = Programs.summary(%Program{typology: typology, rooms: rooms})
      assert summary.useful == "140,0"
      assert summary.built == expected
      assert summary.needs == "100,0"
      assert summary.wishes == "40,0"
    end

    assert Programs.summary(%Program{}).built == "0,0"
  end

  test "low-use warning depends on priority and informed days, not area" do
    for frequency <- [0, 1],
        do: assert(Programs.idle?(%Room{priority: :wish, frequency: frequency}))

    for frequency <- [nil, 2, 7],
        do: refute(Programs.idle?(%Room{priority: :wish, frequency: frequency}))

    refute Programs.idle?(%Room{priority: :need, frequency: 0})
    assert "Quarto principal" in Programs.suggestions()
    assert "Banheiro da suíte" in Programs.suggestions()
    assert "Closet" in Programs.suggestions()
    assert length(Programs.typologies()) == 3
  end

  setup do
    user = user_fixture()
    %{scope: Scope.for_user(user), project: project_fixture(user)}
  end

  test "starts with worksheet areas and saves custom rooms and typology in the owned project", %{
    scope: scope,
    project: project
  } do
    program = Programs.get_program(scope, project)
    assert length(program.rooms) == 15
    assert Programs.summary(program).useful == "140,0"
    assert Programs.summary(program).built == "161,0"

    assert Enum.map(program.rooms, & &1.name) == [
             "Sala de estar",
             "Cozinha",
             "Área de serviço",
             "Suíte principal",
             "Quarto 2",
             "Quarto 3",
             "Banheiro social",
             "Garagem",
             "Varanda",
             "Escritório",
             "Quarto de hóspedes",
             "Despensa",
             "Área gourmet / churrasqueira",
             "Hall / circulação extra",
             "Brinquedoteca"
           ]

    assert Enum.map(program.rooms, &if(&1.area, do: Decimal.to_integer(&1.area))) == [
             30,
             12,
             8,
             30,
             12,
             12,
             6,
             30,
             nil,
             nil,
             nil,
             nil,
             nil,
             nil,
             nil
           ]

    assert Enum.map(program.rooms, & &1.frequency) == [
             7,
             7,
             4,
             7,
             7,
             7,
             7,
             7,
             nil,
             7,
             nil,
             nil,
             7,
             7,
             nil
           ]

    assert Enum.map(program.rooms, & &1.priority) == [
             :need,
             :need,
             :need,
             :need,
             :need,
             :need,
             :need,
             :need,
             :wish,
             :need,
             :wish,
             :wish,
             :wish,
             :wish,
             :wish
           ]

    {:ok, saved} =
      Programs.save_program(scope, program, %{
        "rooms" => [%{"name" => "Ateliê", "area" => "12,5", "frequency" => "7"}],
        "typology" => "traditional"
      })

    loaded = Programs.get_program(scope, project)
    assert loaded.id == saved.id
    assert loaded.typology == :traditional
    assert [%{name: "Ateliê", frequency: 7, area: area}] = loaded.rooms
    assert Decimal.equal?(area, "12.5")
    assert Programs.summary(loaded).built == "16,3"
  end

  test "reloads the association when a preloaded project has an outdated program", %{
    scope: scope,
    project: project
  } do
    preloaded = Repo.preload(project, :program)
    assert preloaded.program == nil

    {:ok, saved} =
      Programs.save_program(scope, Programs.get_program(scope, project), %{"rooms" => []})

    assert Programs.get_program(scope, preloaded).id == saved.id

    preloaded = Repo.preload(project, :program)
    {:ok, updated} = Programs.save_program(scope, saved, %{"typology" => "traditional"})
    assert Programs.get_program(scope, preloaded).typology == updated.typology
  end

  test "foreign projects are rejected on read and write", %{scope: scope, project: project} do
    other = Scope.for_user(user_fixture())
    program = Programs.get_program(scope, project)
    assert_raise Ecto.NoResultsError, fn -> Programs.get_program(other, project) end
    assert_raise Ecto.NoResultsError, fn -> Programs.save_program(other, program, %{}) end
  end

  test "partial first save retains defaults and intentionally empty programs stay empty", %{
    scope: scope,
    project: project
  } do
    program = Programs.get_program(scope, project)
    {:ok, saved} = Programs.save_program(scope, program, %{"typology" => "traditional"})
    assert length(saved.rooms) == 15
    assert Programs.summary(Programs.get_program(scope, project)).built == "182,0"
    {:ok, empty} = Programs.save_program(scope, saved, %{"rooms" => []})
    assert empty.rooms == []
    assert Programs.get_program(scope, project).rooms == []
  end

  test "invalid changes and stale tabs cannot overwrite saved rooms", %{
    scope: scope,
    project: project
  } do
    {:ok, first} =
      Programs.save_program(scope, Programs.get_program(scope, project), %{
        "rooms" => [%{"name" => "Quarto", "area" => "10"}]
      })

    {:ok, updated} = Programs.save_program(scope, first, %{"typology" => "two_storey"})
    assert {:error, _} = Programs.save_program(scope, first, %{"typology" => "traditional"})
    assert {:error, _} = Programs.save_program(scope, updated, %{"typology" => "invalid"})
    assert Programs.get_program(scope, project).typology == :two_storey
  end
end
