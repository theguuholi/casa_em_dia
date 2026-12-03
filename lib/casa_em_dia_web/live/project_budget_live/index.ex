defmodule CasaEmDiaWeb.ProjectBudgetLive.Index do
  use CasaEmDiaWeb, :live_view
  import CasaEmDiaWeb.ProjectBudgetLive.Components
  alias CasaEmDia.Budgets
  alias CasaEmDia.Projects

  @impl true
  def mount(%{"project_id" => id}, _session, socket) do
    project = Projects.get_project!(socket.assigns.current_scope, id)
    budget = Budgets.get_budget(socket.assigns.current_scope, project)

    {:ok,
     socket
     |> assign(project: project, page_title: "Orçamento real — #{project.name}")
     |> assign_budget(budget)}
  end

  @impl true
  def handle_event("validate", %{"budget" => attrs}, socket) do
    case Budgets.save_budget(socket.assigns.current_scope, socket.assigns.budget, attrs) do
      {:ok, budget} ->
        {:noreply, assign_budget(socket, budget, "Salvo")}

      {:error, changeset} ->
        {:noreply,
         assign(socket,
           form: to_form(changeset, action: :validate),
           status:
             "Alterações não salvas. Revise os campos; os totais mantêm os últimos valores válidos."
         )}
    end
  end

  defp assign_budget(socket, budget, status \\ nil) do
    status =
      status ||
        if budget.id,
          do: "As alterações são salvas automaticamente.",
          else: "Parâmetros iniciais da planilha. Seus ajustes serão salvos automaticamente."

    scope = socket.assigns.current_scope
    project = Projects.get_project!(scope, socket.assigns.project.id)

    assign(socket,
      project: project,
      budget: budget,
      status: status,
      estimate: Budgets.estimate(scope, project, budget),
      form: to_form(Budgets.change_budget(scope, budget, %{}))
    )
  end
end
