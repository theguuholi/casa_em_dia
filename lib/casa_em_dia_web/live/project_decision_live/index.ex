defmodule CasaEmDiaWeb.ProjectDecisionLive.Index do
  use CasaEmDiaWeb, :live_view
  import CasaEmDiaWeb.ProjectDecisionLive.Components
  alias CasaEmDia.Decisions
  alias CasaEmDia.Decisions.Comparison
  alias CasaEmDia.Projects

  @impl true
  def mount(%{"project_id" => id}, _session, socket) do
    project = Projects.get_project!(socket.assigns.current_scope, id)
    decision = Decisions.get_decision(socket.assigns.current_scope, project)

    {:ok,
     socket
     |> assign(page_title: "Decisão de caminho — #{project.name}", project: project)
     |> assign_decision(decision)
     |> assign(status: "As alterações são salvas automaticamente.")}
  end

  @impl true
  def handle_event("validate", %{"decision" => attrs}, socket) do
    case Decisions.save_decision(socket.assigns.current_scope, socket.assigns.decision, attrs) do
      {:ok, decision} ->
        {:noreply, socket |> assign_decision(decision) |> assign(status: "Salvo")}

      {:error, changeset} ->
        {:noreply,
         assign(socket,
           form: to_form(changeset, action: :validate),
           status:
             "Alterações não salvas. Revise os campos; a comparação mantém os últimos valores salvos."
         )}
    end
  end

  defp assign_decision(socket, decision) do
    scope = socket.assigns.current_scope
    project = Projects.get_project!(scope, socket.assigns.project.id)
    references = Decisions.references(scope, project)

    assign(socket,
      project: project,
      decision: decision,
      references: references,
      comparison: Comparison.calculate(decision, references, project),
      form: to_form(Decisions.change_decision(scope, decision, %{}))
    )
  end
end
