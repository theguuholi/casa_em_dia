defmodule CasaEmDia.BudgetBasisTest do
  use CasaEmDia.DataCase, async: true
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.Budgets
  alias CasaEmDia.Budgets.{Budget, Estimate}
  alias CasaEmDia.Decisions
  alias CasaEmDia.Lands
  alias CasaEmDia.Lands.{Acquisition, ProjectLand}
  alias CasaEmDia.Planning

  describe "calculate/5 - base personalizada e reserva" do
    test "720 mil mais 15%, sem repetir adicionais, e base por área" do
      budget = %Budget{
        calculation_mode: :total,
        custom_amount: Money.new(72_000_000),
        reserve_override: Decimal.new(15)
      }

      estimate = Estimate.calculate(budget, Decimal.new(180), "SP", :high, nil)
      assert Estimate.money(estimate.subtotal) == Money.new(72_000_000)
      assert Estimate.money(estimate.reserve) == Money.new(10_800_000)
      assert Estimate.money(estimate.total) == Money.new(82_800_000)

      unit = %{
        budget
        | calculation_mode: :per_m2,
          custom_unit_amount: Money.new(400_000),
          reserve_override: Decimal.new(10)
      }

      assert Estimate.money(Estimate.calculate(unit, Decimal.new(180), "SP", :high, nil).total) ==
               Money.new(79_200_000)

      assert Estimate.money(Estimate.calculate(unit, Decimal.new(200), "SP", :high, nil).subtotal) ==
               Money.new(80_000_000)

      assert Estimate.money(
               Estimate.calculate(budget, Decimal.new(200), "SP", :high, nil).subtotal
             ) == Money.new(72_000_000)
    end

    test "modos, valores e reserva inválidos são rejeitados; limpar reserva volta à recomendação" do
      for attrs <- [
            %{calculation_mode: "bad"},
            %{calculation_mode: :total},
            %{calculation_mode: :per_m2},
            %{custom_amount: "0"},
            %{custom_unit_amount: "-1"},
            %{custom_amount: "21474836.48"},
            %{reserve_override: "100.01"},
            %{reserve_override: "-1"},
            %{reserve_override: "1.12345"}
          ] do
        refute Budget.changeset(%Budget{}, attrs).valid?
      end

      assert Budget.changeset(%Budget{}, %{custom_unit_amount: "4000", calculation_mode: :per_m2}).valid?

      changeset =
        Budget.changeset(%Budget{reserve_override: Decimal.new(10)}, %{"reserve_override" => ""})

      assert changeset.valid?
      assert changeset.changes.reserve_override == nil
    end
  end

  describe "balance/2 - aquisição independente do custo da obra" do
    test "saldo explícito prevalece sobre posse antiga, sem apagar preço anunciado" do
      assert Acquisition.balance(
               %ProjectLand{acquisition_status: :paid, asking_price: Money.new(30_000_000)},
               false
             ) == Money.new(0)

      assert Acquisition.balance(
               %ProjectLand{acquisition_status: :paying, outstanding_balance: Money.new(100)},
               true
             ) == Money.new(100)

      assert Acquisition.balance(
               %ProjectLand{acquisition_status: :to_buy, asking_price: Money.new(200)},
               true
             ) == Money.new(200)

      assert Acquisition.balance(nil, true) == Money.new(0)

      assert Acquisition.balance(%ProjectLand{asking_price: Money.new(300)}, false) ==
               Money.new(300)

      assert Acquisition.balance(nil, false) == nil
      assert Acquisition.balance(nil, nil) == nil
    end

    test "persistência exige saldo e preço conforme situação e rejeita valores inválidos" do
      user = user_fixture()
      project = project_fixture(user)
      scope = Scope.for_user(user)
      land = land_fixture(user, project)

      for attrs <- [
            %{acquisition_status: :paying},
            %{acquisition_status: :to_buy, asking_price: nil},
            %{acquisition_status: "bad"},
            %{outstanding_balance: "-1"}
          ] do
        assert {:error, _} = Lands.update_land(scope, project.id, attrs)
      end

      assert {:ok, paid} = Lands.update_land(scope, project.id, %{acquisition_status: :paid})
      assert paid.asking_price == land.asking_price

      assert {:ok, paying} =
               Lands.update_land(scope, project.id, %{
                 acquisition_status: :paying,
                 outstanding_balance: "120000"
               })

      assert paying.outstanding_balance == Money.new(12_000_000)
    end
  end

  describe "timeline/3 - totais derivados e proteção de escopo" do
    test "etapas, itens e meses fecham a base; saldo e reserva ficam separados" do
      user = user_fixture()
      scope = Scope.for_user(user)

      project =
        project_fixture(user, %{construction_standard: :high, available_capital: "900000"})

      land_fixture(user, project, %{acquisition_status: :paid})

      {:ok, budget} =
        Budgets.save_budget(scope, Budgets.get_budget(scope, project), %{
          calculation_mode: :total,
          custom_amount: "720000.01",
          reserve_override: "15"
        })

      estimate = Budgets.estimate(scope, project, budget)
      assert estimate.land_balance == Money.new(0)
      assert Estimate.money(estimate.funding_total) == Money.new(82_800_001)
      assert Estimate.money(estimate.funding_difference) == Money.new(7_199_999)
      timeline = Planning.timeline(scope, project, ~D[2026-11-01])
      assert timeline.total == Money.new(72_000_001)
      assert Enum.sum(Enum.map(timeline.months, & &1.amount.amount)) == timeline.total.amount
      assert Enum.sum(Enum.map(timeline.stages, & &1.amount.amount)) == timeline.total.amount

      for stage <- timeline.stages do
        assert Enum.sum(Enum.map(stage.items, & &1.amount.amount)) == stage.amount.amount
        months = CasaEmDia.Planning.Schedule.stage_months(stage, timeline.months)
        assert length(months) == stage.duration
        assert Enum.sum(Enum.map(months, & &1.amount.amount)) == stage.amount.amount
      end

      decision = Decisions.get_decision(scope, project)

      result =
        Decisions.Comparison.calculate(decision, Decisions.references(scope, project), project)

      assert result.construction == Estimate.money(estimate.total)

      {:ok, _} =
        Lands.update_land(scope, project.id, %{
          acquisition_status: :paying,
          outstanding_balance: "100000"
        })

      refs = Decisions.references(scope, project)

      assert Decisions.Comparison.calculate(decision, refs, project).construction ==
               Money.new(92_800_001)

      assert_raise Ecto.NoResultsError, fn ->
        Planning.timeline(Scope.for_user(user_fixture()), project, ~D[2026-11-01])
      end
    end

    test "rateio conserva os centavos e zero" do
      assert Planning.allocate(Money.new(2), [1, 1, 1]) == [
               Money.new(1),
               Money.new(1),
               Money.new(0)
             ]

      assert Planning.allocate(Money.new(0), [1, 2]) == [Money.new(0), Money.new(0)]
    end
  end

  describe "constraints - bases válidas no banco" do
    test "banco rejeita orçamento sem base e aquisição parcelada sem saldo" do
      user = user_fixture()
      project = project_fixture(user)

      invalid =
        %Budget{project_id: project.id, calculation_mode: :total}
        |> Ecto.Changeset.change()
        |> Ecto.Changeset.check_constraint(:calculation_mode, name: :project_budgets_valid_basis)

      assert {:error, changeset} = Repo.insert(invalid, mode: :savepoint)
      assert errors_on(changeset).calculation_mode
      land = land_fixture(user, project)

      invalid_land =
        land
        |> Ecto.Changeset.change(acquisition_status: :paying)
        |> Ecto.Changeset.check_constraint(:acquisition_status,
          name: :project_lands_valid_acquisition
        )

      assert {:error, changeset} = Repo.update(invalid_land, mode: :savepoint)
      assert errors_on(changeset).acquisition_status
    end
  end
end
