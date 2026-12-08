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

  describe "get_expense!/3 - identificador inválido" do
    test "identificador inválido de edição é tratado como pagamento não encontrado", %{
      scope: scope,
      project: project
    } do
      assert_raise Ecto.NoResultsError, fn ->
        DesignCosts.get_expense!(scope, project.id, "invalid")
      end
    end
  end

  describe "save_item/4 - disciplinas e escopo" do
    test "discipline updates persist separately and reject foreign scope and invalid changes", %{
      scope: scope,
      project: project
    } do
      assert {:ok, _} =
               DesignCosts.save_item(scope, project.id, "structural", %{
                 "responsible" => "Engenheiro",
                 "contracted" => "5000.00"
               })

      assert {:ok, _} =
               DesignCosts.save_item(scope, project.id, "architecture", %{
                 "contracted" => "10000.00"
               })

      assert {:ok, _} =
               DesignCosts.save_item(scope, project.id, "structural", %{
                 "delivery" => ["1", "2"],
                 "before" => ["scope"]
               })

      summary = DesignCosts.summary(scope, project.id)
      assert summary.contracted_total == Money.new(1_500_000)
      assert summary.contracted_count == 2
      structural = Enum.find(summary.items, &(&1.key == "structural"))
      assert structural.agreement.responsible == "Engenheiro"
      assert structural.agreement.contracted == Money.new(500_000)
      assert structural.agreement.before == ["scope"]
      assert structural.progress.count == 2
      assert summary.actual == Money.new(0)

      assert {:error, _} =
               DesignCosts.save_item(scope, project.id, "structural", %{"contracted" => "bad"})

      assert DesignCosts.summary(scope, project.id).contracted_total == summary.contracted_total

      assert_raise Ecto.NoResultsError, fn ->
        DesignCosts.save_item(Scope.for_user(user_fixture()), project.id, "structural", %{})
      end

      assert_raise KeyError, fn -> DesignCosts.save_item(scope, project.id, "other", %{}) end

      assert DesignCosts.summary(scope, project_fixture(scope.user).id).contracted_total ==
               Money.new(0)
    end
  end

  describe "save_checklist/3 - conferências" do
    test "checklist persiste só itens conhecidos e verifica o dono", %{
      scope: scope,
      project: project
    } do
      saved =
        DesignCosts.save_checklist(scope, project.id, %{
          "survey" => "true",
          "unknown" => "true",
          "architecture" => "false"
        })

      assert saved.design_checked_items == ["survey"]
      summary = DesignCosts.summary(scope, project.id)
      assert summary.project.design_checked_items == ["survey"]
      refute summary.completed?
      assert summary.count == 0
      foreign = Scope.for_user(user_fixture())

      assert_raise Ecto.NoResultsError, fn ->
        DesignCosts.save_checklist(foreign, project.id, %{})
      end

      assert DesignCosts.summary(scope, project.id).project.design_checked_items == ["survey"]
      DesignCosts.save_checklist(scope, project.id, %{})
      assert DesignCosts.summary(scope, project.id).completed_count == 0
    end
  end

  describe "update_expense/3 - validação e concorrência" do
    test "edição mantém item e projeto, valida valores e rejeita revisões antigas", %{
      scope: scope,
      project: project
    } do
      {:ok, expense} = DesignCosts.create_expense(scope, project.id, "architecture", attrs())
      assert expense.lock_version == 1
      assert DesignCosts.change_payment(scope, expense, %{}).valid?

      {:ok, updated} =
        DesignCosts.update_expense(scope, expense, %{
          "amount" => "1250.50",
          "description" => "Corrigido",
          "paid_on" => "2026-12-03",
          "item" => "structural",
          "project_id" => Ecto.UUID.generate(),
          "lock_version" => 999
        })

      assert updated.item == :architecture
      assert updated.project_id == project.id
      assert updated.lock_version == 2
      assert updated.amount == Money.new(125_050)
      assert updated.paid_on == ~D[2026-12-03]
      {:error, invalid} = DesignCosts.update_expense(scope, updated, %{"amount" => "10,50"})
      assert invalid.errors[:amount]
      assert DesignCosts.get_expense!(scope, project.id, expense.id).amount == Money.new(125_050)
      {:error, stale} = DesignCosts.update_expense(scope, expense, %{"amount" => "9000"})
      assert stale.errors[:lock_version]
      assert DesignCosts.get_expense!(scope, project.id, expense.id).amount == Money.new(125_050)
    end
  end

  describe "update_expense/3 - acesso protegido" do
    test "não edita pagamento de outra conta ou de outro projeto", %{
      scope: scope,
      project: project
    } do
      {:ok, expense} = DesignCosts.create_expense(scope, project.id, "architecture", attrs())
      other_scope = Scope.for_user(user_fixture())
      other = project_fixture(scope.user, %{name: "Outro"})

      assert_raise Ecto.NoResultsError, fn ->
        DesignCosts.get_expense!(scope, other.id, expense.id)
      end

      assert_raise Ecto.NoResultsError, fn ->
        DesignCosts.get_expense!(scope, project.id, Ecto.UUID.generate())
      end

      assert_raise Ecto.NoResultsError, fn ->
        DesignCosts.update_expense(other_scope, expense, %{"amount" => "1"})
      end

      assert_raise Ecto.NoResultsError, fn ->
        DesignCosts.change_payment(other_scope, expense, %{})
      end

      assert_raise Ecto.NoResultsError, fn ->
        DesignCosts.update_expense(scope, %{expense | project_id: other.id}, %{"amount" => "1"})
      end

      assert DesignCosts.get_expense!(scope, project.id, expense.id).amount == Money.new(200_001)
    end
  end

  describe "create_expense/4 - pagamentos e referências" do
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
      assert empty.planned_total == Money.add(empty.reference, Money.new(2_144_234))

      for item <- empty.items do
        {:ok, expense} = DesignCosts.create_expense(scope, project.id, item.key, attrs())
        assert expense.project_id == project.id
        assert Atom.to_string(expense.item) == item.key
      end

      summary = DesignCosts.summary(scope, project.id)
      assert summary.count == 6
      assert summary.actual == Money.new(1_200_006)
      assert Enum.all?(summary.items, &(length(&1.expenses) == 1))

      assert Enum.map(tl(summary.items), & &1.planned.amount) ==
               [650_000, 320_000, 280_000, 250_000, 644_234]

      assert is_nil(hd(summary.items).excess)

      {:ok, _} =
        DesignCosts.create_expense(scope, project.id, "architecture", %{
          attrs()
          | "amount" => "999999.00"
        })

      assert hd(DesignCosts.summary(scope, project.id).items).excess.amount > 0
    end
  end

  describe "create_expense/4 - validação de entrada" do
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
  end

  describe "list_expenses/2 - acesso protegido" do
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
  end

  describe "changeset/2 - constraints do banco" do
    test "banco rejeita valores inválidos e traduz constraints", %{project: project} do
      valid =
        %Expense{project_id: project.id}
        |> Expense.changeset(Map.put(attrs(), "item", "architecture"))

      {:error, amount} =
        valid |> Ecto.Changeset.put_change(:amount, Money.new(0)) |> Repo.insert()

      assert amount.errors[:amount]

      {:error, description} =
        valid |> Ecto.Changeset.put_change(:description, " ") |> Repo.insert()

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
end
