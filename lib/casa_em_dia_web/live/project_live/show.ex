defmodule CasaEmDiaWeb.ProjectLive.Show do
  use CasaEmDiaWeb, :live_view

  import CasaEmDiaWeb.ProjectBudgetLive.Components, only: [budget_summary: 1, cost_breakdown: 1]

  alias CasaEmDia.{Budgets, Decisions, Lands, Programs, Projects}
  alias CasaEmDia.Budgets.Estimate
  alias CasaEmDia.Decisions.Comparison
  alias CasaEmDia.Lands.Presentation

  @impl true
  def mount(_params, _session, socket), do: {:ok, socket}

  @impl true
  def handle_params(%{"id" => id}, _url, socket) do
    scope = socket.assigns.current_scope
    project = Projects.get_project!(scope, id)
    program = Programs.get_program(scope, project)
    budget = Budgets.get_budget(scope, project)
    estimate = Budgets.estimate(scope, project, budget)
    land = Lands.get_land(scope, project.id)
    decision = Decisions.get_decision(scope, project)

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
