defmodule CasaEmDia.Projects do
  @moduledoc """
  Owns project persistence and access control. Every operation takes the current
  account and queries ownership before returning or changing a persisted project.
  Address similarity is advisory and never blocks multiple projects at one site.
  """
  import Ecto.Query

  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Projects.Project
  alias CasaEmDia.Repo

  @doc "Lists only the account's projects, newest first, with their city and state."
  @spec list_projects(Scope.t()) :: [Project.t()]
  def list_projects(%Scope{user: %{id: owner_id}}) do
    Repo.all(
      from p in Project,
        where: p.owner_id == ^owner_id,
        order_by: [desc: p.inserted_at, desc: p.id],
        preload: [city: :state]
    )
  end

  @doc """
  Fetches an owned project with its city/state and optional additional preloads.
  Pass `[]` (the default) when no extra associations are needed. Missing, foreign
  and malformed IDs raise Ecto.NoResultsError before associations are loaded.
  """
  @spec get_project!(Scope.t(), String.t()) :: Project.t()
  @spec get_project!(Scope.t(), String.t(), list()) :: Project.t()
  def get_project!(%Scope{user: %{id: owner_id}}, id, preloads \\ []) do
    case Ecto.UUID.cast(id) do
      {:ok, uuid} ->
        project =
          Repo.one!(
            from p in Project,
              where: p.id == ^uuid and p.owner_id == ^owner_id,
              preload: ^([city: :state] ++ preloads)
          )

        %{project | state_id: project.city.state_id}

      :error ->
        raise Ecto.NoResultsError, queryable: Project
    end
  end

  @doc "Creates a project owned by the current account; ignores any submitted owner ID."
  @spec create_project(Scope.t(), map()) :: {:ok, Project.t()} | {:error, Ecto.Changeset.t()}
  def create_project(%Scope{user: %{id: owner_id}}, attrs) do
    %Project{owner_id: owner_id} |> Project.changeset(attrs) |> Repo.insert()
  end

  @doc "Updates an owned project after reloading it within the account's scope. Foreign IDs raise Ecto.NoResultsError."
  @spec update_project(Scope.t(), Project.t(), map()) ::
          {:ok, Project.t()} | {:error, Ecto.Changeset.t()}
  def update_project(%Scope{} = scope, %Project{id: id}, attrs) do
    scope |> get_project!(id) |> Project.changeset(attrs) |> Repo.update()
  end

  @doc "Deletes an owned project after checking ownership in the database."
  @spec delete_project(Scope.t(), Project.t()) ::
          {:ok, Project.t()} | {:error, Ecto.Changeset.t()}
  def delete_project(%Scope{} = scope, %Project{id: id}),
    do: scope |> get_project!(id) |> Repo.delete()

  @doc "Builds a form changeset for a new or owned project. Persisted records are reloaded to prevent forged ownership."
  @spec change_project(Scope.t(), Project.t()) :: Ecto.Changeset.t()
  @spec change_project(Scope.t(), Project.t(), map()) :: Ecto.Changeset.t()
  def change_project(scope, project, attrs \\ %{})

  def change_project(%Scope{user: %{id: owner_id}}, %Project{id: nil}, attrs),
    do: Project.changeset(%Project{owner_id: owner_id}, attrs)

  def change_project(%Scope{} = scope, %Project{id: id}, attrs),
    do: scope |> get_project!(id) |> Project.changeset(attrs)

  @doc "Finds up to three other owned projects with the same municipality and normalized address. Incomplete forms return no suggestions."
  @spec similar_projects(Scope.t(), Ecto.Changeset.t()) :: [Project.t()]
  def similar_projects(%Scope{user: %{id: owner_id}}, changeset) do
    city_id = Ecto.Changeset.get_field(changeset, :city_ibge_code)
    address_key = Ecto.Changeset.get_field(changeset, :address_key)
    excluded_id = changeset.data.id || "00000000-0000-0000-0000-000000000000"

    if city_id && address_key && address_key != "" do
      Repo.all(
        from p in Project,
          where:
            p.owner_id == ^owner_id and p.city_ibge_code == ^city_id and
              p.address_key == ^address_key and p.id != ^excluded_id,
          order_by: p.name,
          limit: 3
      )
    else
      []
    end
  end
end
