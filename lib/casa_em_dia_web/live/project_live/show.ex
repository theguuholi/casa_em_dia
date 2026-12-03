defmodule CasaEmDiaWeb.ProjectLive.Show do
  use CasaEmDiaWeb, :live_view

  import CasaEmDiaWeb.ProjectBudgetLive.Components, only: [budget_summary: 1, cost_breakdown: 1]

  alias CasaEmDia.Budgets.{Budget, Estimate}
  alias CasaEmDia.Decisions.{Comparison, Decision}
  alias CasaEmDia.Lands.Presentation
  alias CasaEmDia.Programs
  alias CasaEmDia.Projects

  @impl true
  def mount(_params, _session, socket), do: {:ok, socket}

  @impl true
  def handle_params(%{"id" => id}, _url, socket) do
    scope = socket.assigns.current_scope
    project = Projects.get_project!(scope, id, [:program, :budget, :land, :decision])
    program = project.program || Programs.initial_program(project.id)
    budget = project.budget || %Budget{project_id: project.id}
    land = project.land
    decision = project.decision || %Decision{project_id: project.id}

    estimate =
      Estimate.calculate(
        budget,
        Programs.built_area(program),
        project.city.state.abbreviation,
        project.construction_standard,
        project.available_capital
      )

    references = %{
      area: Programs.built_area(program),
      land_price: land && land.asking_price,
      construction_budget: Estimate.money(estimate.total)
    }

    duplicate_names =
      program.rooms
      |> Enum.frequencies_by(&String.downcase(String.trim(&1.name)))
      |> Enum.filter(fn {_name, count} -> count > 1 end)
      |> Enum.map(&elem(&1, 0))
      |> Enum.sort()

    standard =
      Map.fetch!(%{low: "Baixo", normal: "Normal", high: "Alto"}, project.construction_standard)

    {:noreply,
     assign(socket,
       project: project,
       standard: standard,
       page_title: project.name,
       program: program,
       summary: Programs.summary(program),
       budget: budget,
       estimate: estimate,
       land: land,
       decision: decision,
       comparison: Comparison.calculate(decision, references, project),
       duplicate_names: duplicate_names
     )}
  end
end
