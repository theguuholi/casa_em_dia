defmodule CasaEmDia.Lands do
  @moduledoc "Owns project land dossiers and their atomic checklist writes. Every entry point authorizes the parent project through Accounts.Scope."
  import Ecto.Query
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Lands.LandCheck
  alias CasaEmDia.Lands.ProjectLand
  alias CasaEmDia.Projects
  alias CasaEmDia.Repo

  @doc "Finds the owned project's dossier, or nil. Foreign and invalid projects raise not-found."
  @spec get_land(Scope.t(), String.t()) :: ProjectLand.t() | nil
  def get_land(%Scope{} = scope, project_id) do
    project = Projects.get_project!(scope, project_id)
    Repo.one(from l in ProjectLand, where: l.project_id == ^project.id, preload: [:checks])
  end

  @doc "Builds a scoped form changeset, using a fresh checklist for a project without a dossier."
  @spec change_land(Scope.t(), String.t(), map()) :: Ecto.Changeset.t()
  def change_land(%Scope{user: %{id: actor_id}} = scope, project_id, attrs) do
    land = get_land(scope, project_id) || new_land(project_id)
    ProjectLand.changeset(land, attrs, actor_id)
  end

  @doc "Creates the only dossier for an owned project atomically with its checklist. Duplicate creation returns a changeset error."
  @spec create_land(Scope.t(), String.t(), map()) ::
          {:ok, ProjectLand.t()} | {:error, Ecto.Changeset.t()}
  def create_land(%Scope{user: %{id: actor_id}} = scope, project_id, attrs) do
    project = Projects.get_project!(scope, project_id)
    project.id |> new_land() |> ProjectLand.changeset(attrs, actor_id) |> Repo.insert()
  end

  @doc "Updates the owned project's dossier and checks in one transaction. Missing dossiers raise not-found."
  @spec update_land(Scope.t(), String.t(), map()) ::
          {:ok, ProjectLand.t()} | {:error, Ecto.Changeset.t()}
  def update_land(%Scope{user: %{id: actor_id}} = scope, project_id, attrs) do
    land = get_land(scope, project_id) || raise Ecto.NoResultsError, queryable: ProjectLand
    land |> ProjectLand.changeset(attrs, actor_id) |> Repo.update()
  end

  defp new_land(project_id) do
    %ProjectLand{project_id: project_id, checks: Enum.map(LandCheck.keys(), &%LandCheck{key: &1})}
  end
end
