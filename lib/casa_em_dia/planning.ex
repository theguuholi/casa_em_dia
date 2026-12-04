defmodule CasaEmDia.Planning do
  @moduledoc """
  Owns private schedules, ordered stages, checklists and acyclic dependencies.
  Mutations lock the owned project so template application, ordering and graph
  changes are atomic. Stage edits additionally reject stale revisions. No costs,
  payments or inferred physical progress are stored here.
  """
  import Ecto.Query
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Planning.{Dependency, Schedule, Stage, Template}
  alias CasaEmDia.Projects
  alias CasaEmDia.Projects.Project
  alias CasaEmDia.Repo

  @doc "Loads an owned schedule or nil, without associations unless requested."
  @spec get_schedule(Scope.t(), Ecto.UUID.t()) :: Schedule.t() | nil
  @spec get_schedule(Scope.t(), Ecto.UUID.t(), list()) :: Schedule.t() | nil
  def get_schedule(scope, project_id, preloads \\ []) do
    project = Projects.get_project!(scope, project_id)

    case Repo.get_by(Schedule, project_id: project.id) do
      nil -> nil
      schedule -> Repo.preload(schedule, preloads)
    end
  end

  @doc "Creates or updates the start reference and margin without changing stage dates or household goals."
  @spec save_schedule(Scope.t(), Ecto.UUID.t(), map()) ::
          {:ok, Schedule.t()} | {:error, Ecto.Changeset.t()}
  def save_schedule(scope, project_id, attrs) do
    locked(scope, project_id, fn ->
      schedule =
        Repo.get_by(Schedule, project_id: project_id) || %Schedule{project_id: project_id}

      schedule |> Schedule.changeset(attrs) |> Repo.insert_or_update() |> unwrap()
    end)
  end

  @doc "Lists owned stages in deterministic position order."
  @spec list_stages(Scope.t(), Ecto.UUID.t()) :: [Stage.t()]
  def list_stages(scope, project_id) do
    Projects.get_project!(scope, project_id)
    Repo.all(from s in Stage, where: s.project_id == ^project_id, order_by: [s.position, s.id])
  end

  @doc "Loads a stage only within the owned project; a foreign ID raises not found."
  @spec get_stage!(Scope.t(), Ecto.UUID.t(), Ecto.UUID.t()) :: Stage.t()
  def get_stage!(scope, project_id, stage_id) do
    Projects.get_project!(scope, project_id)
    Repo.one!(from s in Stage, where: s.id == ^stage_id and s.project_id == ^project_id)
  end

  @doc "Appends a stage atomically; submitted ownership, position and revision are ignored."
  @spec create_stage(Scope.t(), Ecto.UUID.t(), map()) ::
          {:ok, Stage.t()} | {:error, Ecto.Changeset.t()}
  def create_stage(scope, project_id, attrs) do
    locked(scope, project_id, fn ->
      position =
        Repo.one(from s in Stage, where: s.project_id == ^project_id, select: max(s.position)) ||
          0

      %Stage{project_id: project_id, position: position + 1}
      |> Stage.changeset(editable(attrs))
      |> Repo.insert()
      |> unwrap()
    end)
  end

  @doc "Updates an owned stage, rejecting stale revisions and preserving ordering."
  @spec update_stage(Scope.t(), Stage.t(), map()) ::
          {:ok, Stage.t()} | {:error, Ecto.Changeset.t()}
  def update_stage(scope, stage, attrs) do
    locked(scope, stage.project_id, fn ->
      stored = get_stage!(scope, stage.project_id, stage.id)

      %{stored | lock_version: stage.lock_version}
      |> Stage.changeset(editable(attrs))
      |> Ecto.Changeset.optimistic_lock(:lock_version)
      |> Repo.update(
        stale_error_field: :lock_version,
        stale_error_message: "recarregue a etapa antes de salvar"
      )
      |> unwrap()
    end)
  end

  @doc "Marks one known checklist item, deriving completion without inventing actual dates."
  @spec set_check(Scope.t(), Stage.t(), Ecto.UUID.t(), boolean()) ::
          {:ok, Stage.t()} | {:error, Ecto.Changeset.t() | :item_not_found}
  def set_check(scope, stage, item_id, checked) when is_boolean(checked) do
    stored = get_stage!(scope, stage.project_id, stage.id)

    if Enum.any?(stored.checklist, &(&1.id == item_id)) do
      items =
        Enum.map(stored.checklist, fn item ->
          %{
            id: item.id,
            label: item.label,
            checked: if(item.id == item_id, do: checked, else: item.checked)
          }
        end)

      update_stage(scope, stage, %{checklist: items})
    else
      {:error, :item_not_found}
    end
  end

  @doc "Deletes an owned stage and its dependency edges, rejecting a stale revision."
  @spec delete_stage(Scope.t(), Stage.t()) :: {:ok, Stage.t()} | {:error, Ecto.Changeset.t()}
  def delete_stage(scope, stage) do
    locked(scope, stage.project_id, fn ->
      stored = get_stage!(scope, stage.project_id, stage.id)

      %{stored | lock_version: stage.lock_version}
      |> Ecto.Changeset.change()
      |> Ecto.Changeset.optimistic_lock(:lock_version)
      |> Repo.delete(stale_error_field: :lock_version)
      |> unwrap()
    end)
  end

  @doc "Reorders the complete set of owned stages atomically; missing, foreign or repeated IDs are rejected."
  @spec reorder_stages(Scope.t(), Ecto.UUID.t(), [Ecto.UUID.t()]) ::
          {:ok, [Stage.t()]} | {:error, :invalid_order}
  def reorder_stages(scope, project_id, ids) do
    locked(scope, project_id, fn ->
      stages = list_stages(scope, project_id)
      if Enum.sort(ids) != Enum.sort(Enum.map(stages, & &1.id)), do: Repo.rollback(:invalid_order)
      Repo.query!("SET CONSTRAINTS project_stages_project_position DEFERRED")

      for {id, position} <- Enum.with_index(ids, 1) do
        Repo.update_all(from(s in Stage, where: s.project_id == ^project_id and s.id == ^id),
          set: [position: position],
          inc: [lock_version: 1]
        )
      end

      list_stages(scope, project_id)
    end)
  end

  @doc "Creates a dependency between owned stages; serialization prevents concurrent cycles. Dates may overlap."
  @spec add_dependency(Scope.t(), Ecto.UUID.t(), Ecto.UUID.t(), Ecto.UUID.t()) ::
          {:ok, Dependency.t()} | {:error, Ecto.Changeset.t() | :cycle}
  @spec add_dependency(Scope.t(), Ecto.UUID.t(), Ecto.UUID.t(), Ecto.UUID.t(), map()) ::
          {:ok, Dependency.t()} | {:error, Ecto.Changeset.t() | :cycle}
  def add_dependency(scope, project_id, predecessor, successor, attrs \\ %{}) do
    locked(scope, project_id, fn ->
      get_stage!(scope, project_id, predecessor)
      get_stage!(scope, project_id, successor)

      edges =
        Repo.all(
          from d in Dependency,
            where: d.project_id == ^project_id,
            select: {d.predecessor_id, d.successor_id}
        )

      if reaches?(edges, successor, predecessor, MapSet.new()), do: Repo.rollback(:cycle)

      %Dependency{project_id: project_id, predecessor_id: predecessor, successor_id: successor}
      |> Dependency.changeset(attrs)
      |> Repo.insert()
      |> unwrap()
    end)
  end

  @doc "Removes only a dependency belonging to the owned project."
  @spec remove_dependency(Scope.t(), Ecto.UUID.t(), Ecto.UUID.t()) ::
          {:ok, Dependency.t()} | {:error, term()}
  def remove_dependency(scope, project_id, id) do
    locked(scope, project_id, fn ->
      dependency =
        Repo.one!(from d in Dependency, where: d.project_id == ^project_id and d.id == ^id)

      dependency
      |> Repo.delete()
      |> unwrap()
    end)
  end

  @doc "Applies the seven-stage model once. Unknown start leaves all dates blank; repeated calls never duplicate or overwrite stages."
  @spec apply_template(Scope.t(), Ecto.UUID.t()) :: {:ok, Schedule.t()} | {:error, term()}
  @spec apply_template(Scope.t(), Ecto.UUID.t(), Date.t() | nil) ::
          {:ok, Schedule.t()} | {:error, term()}
  def apply_template(scope, project_id, start_date \\ nil) do
    locked(scope, project_id, fn ->
      schedule =
        Repo.get_by(Schedule, project_id: project_id) || %Schedule{project_id: project_id}

      if is_nil(schedule.template_applied_at) and list_stages(scope, project_id) != [],
        do: Repo.rollback(:stages_already_exist)

      if is_nil(schedule.template_applied_at) do
        install_template(schedule, start_date || schedule.start_date)
      end

      get_schedule(scope, project_id,
        stages: from(s in Stage, order_by: s.position),
        dependencies: []
      )
    end)
  end

  defp install_template(schedule, start_date) do
    stages =
      Enum.map(Template.stages(start_date), fn attrs ->
        %Stage{project_id: schedule.project_id} |> Stage.changeset(attrs) |> Repo.insert!()
      end)

    Enum.each(Template.dependencies(), fn {from, to, kind} ->
      %Dependency{
        project_id: schedule.project_id,
        predecessor_id: Enum.at(stages, from).id,
        successor_id: Enum.at(stages, to).id
      }
      |> Dependency.changeset(%{kind: kind})
      |> Repo.insert!()
    end)

    schedule
    |> Schedule.changeset(%{start_date: start_date})
    |> Ecto.Changeset.put_change(
      :template_applied_at,
      DateTime.utc_now() |> DateTime.truncate(:second)
    )
    |> Repo.insert_or_update!()
  end

  defp editable(attrs), do: Map.drop(attrs, [:position, "position"])

  defp locked(scope, project_id, fun) do
    Projects.get_project!(scope, project_id)

    Repo.transaction(fn ->
      Repo.one!(
        from p in Project,
          where: p.id == ^project_id and p.owner_id == ^scope.user.id,
          lock: "FOR UPDATE"
      )

      fun.()
    end)
  end

  defp unwrap({:ok, value}), do: value
  defp unwrap({:error, error}), do: Repo.rollback(error)

  defp reaches?(_edges, node, node, _seen), do: true

  defp reaches?(edges, node, target, seen) do
    if MapSet.member?(seen, node) do
      false
    else
      edges
      |> Enum.filter(fn {from, _to} -> from == node end)
      |> Enum.any?(fn {_from, to} -> reaches?(edges, to, target, MapSet.put(seen, node)) end)
    end
  end
end
