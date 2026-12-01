defmodule CasaEmDia.ProgramsFixtures do
  @moduledoc "Fixtures for a previously saved empty program, distinct from a new project's worksheet defaults."
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Programs

  def empty_program_fixture(user, project) do
    scope = Scope.for_user(user)

    {:ok, program} =
      Programs.save_program(scope, Programs.get_program(scope, project.id), %{"rooms" => []})

    program
  end
end
