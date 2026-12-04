defmodule CasaEmDia.PlanningConcurrencyTest do
  use ExUnit.Case, async: false
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Planning
  alias CasaEmDia.Repo
  alias Ecto.Adapters.SQL.Sandbox

  test "independent connections serialize template, ordering and opposing dependencies" do
    {user, project, city, state} =
      Sandbox.unboxed_run(Repo, fn ->
        user = user_fixture()

        state =
          Repo.insert!(%CasaEmDia.Geography.State{
            id: 999,
            name: "Concurrency fixture",
            abbreviation: "ZZ"
          })

        city =
          Repo.insert!(%CasaEmDia.Geography.City{
            id: 9_999_999,
            name: "Concurrency fixture",
            search_name: "concurrency fixture",
            state_id: state.id
          })

        {:ok, project} =
          CasaEmDia.Projects.create_project(
            Scope.for_user(user),
            project_attributes(%{state_id: state.id, city_ibge_code: city.id})
          )

        {user, project, city, state}
      end)

    scope = Scope.for_user(user)

    try do
      results = concurrent(fn -> Planning.apply_template(scope, project.id) end)
      assert [{:ok, a}, {:ok, b}] = results
      assert a.id == b.id
      ids = Enum.map(a.stages, & &1.id)
      assert length(ids) == 7
      assert Enum.map(b.stages, & &1.id) == ids

      tasks =
        for order <- [ids, Enum.reverse(ids)] do
          Task.async(fn ->
            Sandbox.unboxed_run(Repo, fn -> Planning.reorder_stages(scope, project.id, order) end)
          end)
        end

      for task <- tasks, do: assert({:ok, _} = Task.await(task))
      stages = Sandbox.unboxed_run(Repo, fn -> Planning.list_stages(scope, project.id) end)
      assert Enum.map(stages, & &1.position) == Enum.to_list(1..7)
      assert Enum.sort(Enum.map(stages, & &1.id)) == Enum.sort(ids)

      {left, right} =
        Sandbox.unboxed_run(Repo, fn ->
          {:ok, left} = Planning.create_stage(scope, project.id, %{name: "Frente A"})
          {:ok, right} = Planning.create_stage(scope, project.id, %{name: "Frente B"})
          {left, right}
        end)

      tasks =
        for {from, to} <- [{left.id, right.id}, {right.id, left.id}] do
          Task.async(fn ->
            Sandbox.unboxed_run(Repo, fn ->
              Planning.add_dependency(scope, project.id, from, to)
            end)
          end)
        end

      results = Enum.map(tasks, &Task.await/1)
      assert Enum.count(results, &match?({:ok, _}, &1)) == 1
      assert Enum.count(results, &(&1 == {:error, :cycle})) == 1
    after
      Sandbox.unboxed_run(Repo, fn ->
        Repo.delete!(user)
        Repo.delete!(city)
        Repo.delete!(state)
      end)
    end
  end

  defp concurrent(fun) do
    tasks = for _ <- 1..2, do: Task.async(fn -> Sandbox.unboxed_run(Repo, fun) end)
    Enum.map(tasks, &Task.await/1)
  end
end
