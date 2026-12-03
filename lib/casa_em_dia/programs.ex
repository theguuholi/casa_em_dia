defmodule CasaEmDia.Programs do
  @moduledoc """
  Owns project room programs, authorization, autosave and spatial estimates.
  New programs start with editable worksheet defaults. Suggestions allow adding
  more rooms without replacing the owner's saved decisions.
  Only valid programs are saved; stale revisions return a changeset error.
  """
  import Ecto.Query
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Programs.Program
  alias CasaEmDia.Programs.Room
  alias CasaEmDia.Projects
  alias CasaEmDia.Projects.Project
  alias CasaEmDia.Repo

  @suggestions [
    "Sala de estar",
    "Cozinha",
    "Área de serviço",
    "Quarto principal",
    "Banheiro da suíte",
    "Closet",
    "Quarto",
    "Banheiro social",
    "Garagem",
    "Varanda",
    "Escritório",
    "Quarto de hóspedes",
    "Despensa",
    "Área gourmet / churrasqueira",
    "Brinquedoteca"
  ]

  @initial_rooms [
    {"Sala de estar", :need, 7, 30},
    {"Cozinha", :need, 7, 12},
    {"Área de serviço", :need, 4, 8},
    {"Suíte principal", :need, 7, 30},
    {"Quarto 2", :need, 7, 12},
    {"Quarto 3", :need, 7, 12},
    {"Banheiro social", :need, 7, 6},
    {"Garagem", :need, 7, 30},
    {"Varanda", :wish, nil, nil},
    {"Escritório", :need, 7, nil},
    {"Quarto de hóspedes", :wish, nil, nil},
    {"Despensa", :wish, nil, nil},
    {"Área gourmet / churrasqueira", :wish, 7, nil},
    {"Hall / circulação extra", :wish, 7, nil},
    {"Brinquedoteca", :wish, nil, nil}
  ]

  @doc "Returns optional room suggestions; none is automatically added to a project."
  @spec suggestions() :: [String.t()]
  def suggestions, do: @suggestions

  @doc "Returns the three construction types and their persisted enum values."
  @spec typologies() :: [{String.t(), Program.typology()}]
  def typologies,
    do: [
      {"Térrea integrada · 1,15", :integrated},
      {"Térrea tradicional · 1,30", :traditional},
      {"Sobrado · 1,45", :two_storey}
    ]

  @doc "Preloads an owned project's program, or returns editable worksheet defaults before its first save. Refreshes previously loaded associations."
  @spec get_program(Scope.t(), Project.t()) :: Program.t()
  def get_program(%Scope{user: %{id: owner_id}}, %Project{owner_id: owner_id} = project) do
    Repo.preload(project, :program, force: true).program || initial_program(project.id)
  end

  def get_program(_scope, %Project{}) do
    raise Ecto.NoResultsError, queryable: Project
  end

  @doc "Validates editable fields after verifying the program belongs to an owned project."
  @spec change_program(Scope.t(), Program.t(), map()) :: Ecto.Changeset.t()
  def change_program(scope, program, attrs) do
    attrs = Map.new(attrs, fn {key, value} -> {to_string(key), value} end)
    params = Map.merge(form_params(program), attrs)
    scope |> owned_program(program) |> Program.changeset(params)
  end

  @doc "Saves valid changes with revision checking. Foreign project/program IDs raise Ecto.NoResultsError."
  @spec save_program(Scope.t(), Program.t(), map()) ::
          {:ok, Program.t()} | {:error, Ecto.Changeset.t()}
  def save_program(scope, program, attrs) do
    scope
    |> change_program(program, attrs)
    |> Ecto.Changeset.optimistic_lock(:lock_version)
    |> Repo.insert_or_update(
      stale_error_field: :lock_version,
      stale_error_message:
        "os ambientes foram alterados em outra aba; recarregue antes de continuar"
    )
  end

  @doc "Returns editable form parameters, retaining room IDs and order across autosaves."
  @spec form_params(Program.t()) :: map()
  def form_params(program) do
    %{
      "typology" => Atom.to_string(program.typology),
      "rooms" =>
        Enum.map(program.rooms, fn room ->
          %{
            "id" => room.id,
            "name" => room.name,
            "priority" => Atom.to_string(room.priority),
            "frequency" => room.frequency,
            "area" => if(room.area, do: Decimal.to_string(room.area, :normal), else: nil)
          }
        end)
    }
  end

  @doc "Summarizes saved useful and built areas with exact decimal arithmetic and one-decimal display."
  @spec summary(Program.t()) :: %{
          useful: String.t(),
          built: String.t(),
          factor: String.t(),
          needs: String.t(),
          wishes: String.t()
        }
  def summary(program) do
    useful = total(program.rooms)
    factor = factor(program.typology)

    %{
      useful: format_area(useful),
      built: format_area(Decimal.mult(useful, factor)),
      factor: String.replace(factor, ".", ","),
      needs: format_area(total(Enum.filter(program.rooms, &(&1.priority == :need)))),
      wishes: format_area(total(Enum.filter(program.rooms, &(&1.priority == :wish))))
    }
  end

  @doc "Returns the exact estimated built area, before display rounding, for other project features."
  @spec built_area(Program.t()) :: Decimal.t()
  def built_area(program), do: Decimal.mult(total(program.rooms), factor(program.typology))

  @doc "Flags wishes with an explicitly informed frequency below two days a week, regardless of area."
  @spec idle?(Room.t()) :: boolean()
  def idle?(room),
    do: room.priority == :wish and not is_nil(room.frequency) and room.frequency < 2

  @doc "Builds unsaved worksheet defaults for a project without querying or persisting records."
  @spec initial_program(Ecto.UUID.t()) :: Program.t()
  def initial_program(project_id) do
    rooms =
      Enum.map(@initial_rooms, fn {name, priority, frequency, area} ->
        %Room{
          id: Ecto.UUID.generate(),
          name: name,
          priority: priority,
          frequency: frequency,
          area: if(area, do: Decimal.new(area))
        }
      end)

    %Program{project_id: project_id, rooms: rooms}
  end

  defp owned_program(scope, %Program{project_id: project_id, id: nil, rooms: rooms}) do
    project = Projects.get_project!(scope, project_id)
    %Program{project_id: project.id, rooms: rooms}
  end

  defp owned_program(scope, %Program{project_id: project_id, id: id, lock_version: version}) do
    project = Projects.get_project!(scope, project_id)
    program = Repo.one!(from p in Program, where: p.id == ^id and p.project_id == ^project.id)
    %{program | lock_version: version}
  end

  defp total(rooms),
    do:
      Enum.reduce(rooms, Decimal.new(0), fn room, sum ->
        Decimal.add(sum, room.area || Decimal.new(0))
      end)

  defp factor(:integrated), do: "1.15"
  defp factor(:traditional), do: "1.30"
  defp factor(:two_storey), do: "1.45"

  defp format_area(value),
    do:
      value
      |> Decimal.round(1, :half_up)
      |> Decimal.to_string(:normal)
      |> String.replace(".", ",")
end
