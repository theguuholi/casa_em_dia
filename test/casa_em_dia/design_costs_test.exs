defmodule CasaEmDia.DesignCostsTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.{Budgets, DesignCosts, Repo}
  alias CasaEmDia.DesignCosts.Expense

  setup do
    user = user_fixture()
    %{scope: Scope.for_user(user), project: project_fixture(user)}
  end

  defp attrs, do: %{"amount" => "2000.01", "paid_on" => "2026-12-04", "description" => "Entrada"}

  test "registra todos os itens sem copiar previsões e usa honorários reais", %{
    scope: scope,
    project: project
  } do
    budget = Budgets.get_budget(scope, project)
    {:ok, _} = Budgets.save_budget(scope, budget, %{fee_per_m2: "100.00"})
    empty = DesignCosts.summary(scope, project.id)
    assert empty.actual == Money.new(0)
    assert empty.count == 0
    assert empty.reference == CasaEmDia.Budgets.Estimate.money(Decimal.mult(empty.area, 10_000))
    assert empty.fee_per_m2 == Money.new(10_000)

    for item <- empty.items do
      {:ok, expense} = DesignCosts.create_expense(scope, project.id, item.key, attrs())
      assert expense.project_id == project.id
      assert Atom.to_string(expense.item) == item.key
    end

    summary = DesignCosts.summary(scope, project.id)
    assert summary.count == 6
    assert summary.actual == Money.new(1_200_006)
    assert Enum.all?(summary.items, &(length(&1.expenses) == 1))
    assert Enum.all?(tl(summary.items), &is_nil(&1.planned))
    assert is_nil(hd(summary.items).excess)

    {:ok, _} =
      DesignCosts.create_expense(scope, project.id, "architecture", %{
        attrs()
        | "amount" => "999999.00"
      })

    assert hd(DesignCosts.summary(scope, project.id).items).excess.amount > 0
  end

  test "valida formulário e impede manipulação de item e projeto", %{
    scope: scope,
    project: project
  } do
    assert DesignCosts.change_expense("structural", attrs()).valid?
    {:error, invalid} = DesignCosts.create_expense(scope, project.id, "bad", attrs())
    assert invalid.errors[:item]

    {:error, invalid} =
      DesignCosts.create_expense(scope, project.id, "architecture", %{attrs() | "amount" => "0"})

    assert invalid.errors[:amount]

    {:ok, expense} =
      DesignCosts.create_expense(
        scope,
        project.id,
        "structural",
        Map.merge(attrs(), %{"item" => "architecture", "project_id" => Ecto.UUID.generate()})
      )

    assert expense.item == :structural
    assert expense.project_id == project.id
    assert length(DesignCosts.list_expenses(scope, project.id)) == 1
  end

  test "outra conta e projetos inexistentes não acessam nem gravam", %{
    scope: scope,
    project: project
  } do
    other_scope = Scope.for_user(user_fixture())

    for id <- [project.id, Ecto.UUID.generate()] do
      assert_raise Ecto.NoResultsError, fn -> DesignCosts.list_expenses(other_scope, id) end
      assert_raise Ecto.NoResultsError, fn -> DesignCosts.summary(other_scope, id) end

      assert_raise Ecto.NoResultsError, fn ->
        DesignCosts.create_expense(other_scope, id, "architecture", attrs())
      end
    end

    assert DesignCosts.list_expenses(scope, project.id) == []
  end

  test "banco rejeita valores inválidos e traduz constraints", %{project: project} do
    valid =
      %Expense{project_id: project.id}
      |> Expense.changeset(Map.put(attrs(), "item", "architecture"))

    {:error, amount} = valid |> Ecto.Changeset.put_change(:amount, Money.new(0)) |> Repo.insert()
    assert amount.errors[:amount]
    {:error, description} = valid |> Ecto.Changeset.put_change(:description, " ") |> Repo.insert()
    assert description.errors[:description]

    {:error, missing} =
      %Expense{project_id: Ecto.UUID.generate()}
      |> Expense.changeset(Map.put(attrs(), "item", "architecture"))
      |> Repo.insert()

    assert missing.errors[:project_id]

    for {item, amount, description} <- [
          {"unknown", 100, "ok"},
          {"architecture", -1, "ok"},
          {"architecture", 1, ""}
        ] do
      assert_raise Postgrex.Error, fn ->
        Repo.transaction(fn ->
          Repo.query!(
            "INSERT INTO project_design_expenses (id, project_id, item, amount, paid_on, description, inserted_at, updated_at) VALUES (gen_random_uuid(), $1::text::uuid, $2, $3, CURRENT_DATE, $4, NOW(), NOW())",
            [project.id, item, amount, description]
          )
        end)
      end
    end
  end
end
