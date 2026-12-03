defmodule CasaEmDiaWeb.PlanningPreviewHTML.ComponentsTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  alias CasaEmDiaWeb.{ComponentHost, PlanningPreviewHTML, PlanningPreviewSamples}

  describe "Timeline com dados estáticos" do
    test "mostra cada etapa e os totais fornecidos sem formulários", %{conn: conn} do
      props = PlanningPreviewSamples.timeline()
      view = component(conn, :timeline, props)
      assert has_element?(view, "#preview-total", "R$574,838.93")
      assert has_element?(view, "#preview-reserve", "R$77,603.26")
      assert has_element?(view, "#preview-grand-total", "R$652,442.19")

      for stage <- props.stages do
        assert has_element?(view, "#preview-stage-#{stage.id} h3", stage.name)
        assert has_element?(view, "#preview-stage-#{stage.id}", to_string(stage.amount))
        assert has_element?(view, "#preview-stage-#{stage.id}", stage.period)
      end

      assert has_element?(view, "#preview-stage-link[href='/planning-preview/stage']")
      assert has_element?(view, "#preview-months > div:nth-child(6)", "R$91,974.23")
      refute has_element?(view, "form, dialog, [phx-hook]")
    end
  end

  describe "Detalhe financeiro da etapa" do
    test "separa o executivo e cada item do previsto dos gastos", %{conn: conn} do
      stage = hd(PlanningPreviewSamples.stages())

      view =
        component(conn, :stage, %{
          stage: stage,
          scenario: PlanningPreviewSamples.scenario("filled")
        })

      assert has_element?(view, "#stage-reference", "R$34,490.34")
      assert has_element?(view, "#stage-planned", "R$34,490.34")
      assert has_element?(view, "#stage-actual", "R$12,000.00")
      assert has_element?(view, "#stage-balance", "R$22,490.34")

      for item <- stage.items do
        assert has_element?(view, "#stage-items dt", item.name)
        assert has_element?(view, "#stage-items dd", to_string(item.amount))
        assert has_element?(view, "#stage-items small", item.scope)
      end

      assert has_element?(view, "#expense-example", "Parcela inicial")
      assert has_element?(view, "#preview-new-expense[href='/planning-preview/expenses/new']")

      assert has_element?(
               view,
               "#preview-edit-expense[href='/planning-preview/expenses/example/edit']"
             )

      assert has_element?(view, "#preview-state-filled[aria-current='page']")
    end

    test "estado vazio não confunde previsão com pagamento", %{conn: conn} do
      view =
        component(conn, :stage, %{
          stage: hd(PlanningPreviewSamples.stages()),
          scenario: PlanningPreviewSamples.scenario("empty")
        })

      assert has_element?(view, "#stage-actual", "R$0.00")
      assert has_element?(view, "#expenses-empty", "Nenhum gasto registrado")
      refute has_element?(view, "#expense-example")
    end

    test "gasto acima do previsto mostra excesso e aviso", %{conn: conn} do
      view =
        component(conn, :stage, %{
          stage: hd(PlanningPreviewSamples.stages()),
          scenario: PlanningPreviewSamples.scenario("over-budget")
        })

      assert has_element?(view, "#stage-actual", "R$36,000.00")
      assert has_element?(view, "#stage-balance", "R$1,509.66")
      assert has_element?(view, "#stage-over-budget", "ultrapassam o previsto")
      refute has_element?(view, "#preview-edit-expense")
    end
  end

  describe "Formulários apenas visuais" do
    test "novo gasto tem campos rotulados e não permite envio", %{conn: conn} do
      view = component(conn, :expense, %{editing?: false, expense: nil})

      for id <- ["description", "amount", "date", "reason"] do
        assert has_element?(view, "label[for='expense-#{id}']")
        assert has_element?(view, "#expense-#{id}")
      end

      assert has_element?(view, "#expense-save[type='button'][disabled]", "Registrar gasto")
      assert has_element?(view, "#expense-save-help", "Salvar ficará disponível")
      refute has_element?(view, "form, [phx-change], [phx-submit], dialog")
    end

    test "edição apresenta o lançamento de exemplo com justificativa", %{conn: conn} do
      view =
        component(conn, :expense, %{
          editing?: true,
          expense: hd(PlanningPreviewSamples.scenario("filled").expenses)
        })

      assert has_element?(view, "#expense-title", "Editar lançamento")

      assert has_element?(
               view,
               "#expense-description[value='Entrada do projeto arquitetônico executivo']"
             )

      assert has_element?(view, "#expense-date[value='2027-01-12']")
      assert has_element?(view, "#expense-reason", "Parcela inicial")
      assert has_element?(view, "#expense-save[disabled]", "Salvar alteração")
    end
  end

  defp component(conn, name, props) do
    {:ok, view, _html} =
      live_isolated(conn, ComponentHost,
        session: %{"module" => PlanningPreviewHTML, "component" => name, "props" => props}
      )

    view
  end
end
