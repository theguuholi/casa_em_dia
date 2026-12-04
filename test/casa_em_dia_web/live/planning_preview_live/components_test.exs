defmodule CasaEmDiaWeb.PlanningPreviewLive.ComponentsTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  alias CasaEmDiaWeb.ComponentHost
  alias CasaEmDiaWeb.PlanningPreviewLive.{Components, Samples}

  describe "Timeline com dados estáticos" do
    test "explica o calendário ilustrativo e as frentes simultâneas", %{conn: conn} do
      view = component(conn, :timeline, Samples.timeline())

      assert has_element?(
               view,
               "#preview-calendar-source",
               "O calendário acompanha a data escolhida"
             )

      assert has_element?(view, "#parallel-help", "responsável técnico")
      assert has_element?(view, "#parallel-help", "conferidas e testadas")
      assert has_element?(view, "#parallel-help", "não são despesas adicionais")
      assert has_element?(view, "#stage-overlaps-1 li", "Fundação e infraestrutura · Mar 2027")

      assert has_element?(
               view,
               "#stage-overlaps-1 li",
               "Estrutura, alvenaria e cobertura · Abr 2027"
             )

      for stage <- Samples.timeline().stages do
        selected = component(conn, :timeline, Map.put(Samples.timeline(), :selected_stage, stage))

        for overlap <- stage.overlaps do
          assert has_element?(
                   selected,
                   "#stage-overlaps-#{stage.id} li",
                   "#{overlap.name} · #{overlap.period}"
                 )
        end

        assert has_element?(selected, "#preview-selected-stage h3", stage.name)
      end

      assert has_element?(view, "#parallel-help", "regularização final fica após a conclusão")
      refute has_element?(view, "#project-duration-form, #parallel-title")
    end

    test "mostra cada etapa e os totais fornecidos sem formulários", %{conn: conn} do
      props = Samples.timeline()
      view = component(conn, :timeline, props)
      assert has_element?(view, "#preview-total", "R$574,838.93")
      assert has_element?(view, "#preview-reserve", "R$77,603.26")
      assert has_element?(view, "#preview-grand-total", "R$652,442.19")

      assert has_element?(view, "h1#planning-title", "Planejamento da obra")
      assert has_element?(view, "#preview-projects[href='/projects'][data-phx-link='redirect']")
      assert has_element?(view, "#preview-notice", "não são salvos")
      assert has_element?(view, "dl dd", "12 meses")
      assert has_element?(view, "dl dd", "R$91,974.23")
      assert has_element?(view, "section[aria-label='Timeline de demonstração'] > p", "15%")

      assert has_element?(
               view,
               "section[aria-label='Timeline de demonstração'] > p",
               "Fevereiro / 2028"
             )

      refute has_element?(view, "#cash-title, #preview-months")
      assert has_element?(view, "section > p", "Terreno não incluído")

      for stage <- props.stages do
        assert has_element?(view, "#preview-stage-#{stage.id} h3", stage.name)

        assert has_element?(view, "#stage-status-#{stage.id}", "Pendente")
        assert has_element?(view, "#stage-circle-#{stage.id}[role='img']")
        assert has_element?(view, "#stage-ring-#{stage.id}[stroke-dasharray='0.0 100']")
        refute has_element?(view, "#preview-stage-#{stage.id} input[type='checkbox']")
        assert has_element?(view, "#preview-stage-#{stage.id}", to_string(stage.amount))
        assert has_element?(view, "#select-stage-#{stage.id}[title='#{stage.period}']")

        assert has_element?(
                 view,
                 "#stage-bar-#{stage.id}[style='#{stage.bar_style}']"
               )
      end

      assert has_element?(view, "#preview-stage-link[href='/planning-preview/stage']")
      assert has_element?(view, "form#preview-calendar input[type='month']")
      refute has_element?(view, "dialog, [phx-hook]")
    end
  end

  describe "Detalhe financeiro da etapa" do
    test "separa o executivo e cada item do previsto dos gastos", %{conn: conn} do
      stage = hd(Samples.stages())

      view =
        component(conn, :stage, %{
          stage: stage,
          scenario: Samples.scenario("filled")
        })

      assert has_element?(view, "#stage-reference", "R$34,490.34")
      assert has_element?(view, "#stage-planned", "R$34,490.34")
      assert has_element?(view, "#stage-actual", "R$12,000.00")
      assert has_element?(view, "#stage-balance", "R$22,490.34")

      for {item, index} <- Enum.with_index(stage.items, 1) do
        row = "#cost-item-#{stage.id}-#{index}"
        assert has_element?(view, row <> " h3", item.name)
        assert has_element?(view, row <> " dd", to_string(item.amount))
        assert has_element?(view, row <> " p", item.scope)
      end

      for item <- Samples.checklist(nil).stage_progress[1].items do
        assert has_element?(
                 view,
                 "#stage-checklist-form-1 input#checklist-#{item.id}[type='checkbox']"
               )

        assert has_element?(view, "label:has(input#checklist-#{item.id})", item.label)
      end

      assert has_element?(view, "#stage-title", stage.name)
      assert has_element?(view, "#preview-notice", "sem persistência")
      assert has_element?(view, "#preview-back[data-phx-link='redirect']")
      assert has_element?(view, "#stage-items-title", "Custos por item")

      assert has_element?(
               view,
               "#payment-1-1-1 h4",
               "Entrada do projeto arquitetônico executivo"
             )

      assert has_element?(view, "#payment-1-1-1 strong", "R$12,000.00")
      assert has_element?(view, "#payment-1-1-1 p", "2027-01-12")

      refute has_element?(view, "nav[aria-label='Estados de demonstração']")
      refute has_element?(view, "#stage-over-budget")

      for title <- [
            "Como ler os valores",
            "Antes de começar",
            "O que acompanhar",
            "Previsão mensal"
          ] do
        assert has_element?(view, "aside section h2", title)
      end

      for {text, index} <-
            Enum.with_index(
              [
                "Conferir levantamento e sondagem.",
                "Compatibilizar os projetos.",
                "Acompanhar as aprovações necessárias."
              ],
              1
            ) do
        assert has_element?(view, "aside ul > li:nth-child(#{index})", text)
      end

      assert has_element?(view, "aside dl", "Janeiro / 2027")
      assert has_element?(view, "aside dl", "Fevereiro / 2027")
      assert has_element?(view, "aside dl dd", "R$8,622.59")

      assert has_element?(view, "#payment-1-1-1", "Parcela inicial")
      refute has_element?(view, "#preview-new-expense, #preview-edit-expense")
      assert has_element?(view, "#payment-history-1-1 summary", "Ver 1 lançamento")
      assert has_element?(view, "#edit-payment-1-1-1 summary", "Editar lançamento")
      assert has_element?(view, "#edit-amount-1-1-1[value='R$12,000.00']")
      assert has_element?(view, "#edit-save-1-1-1[disabled]")
      assert has_element?(view, "#payment-amount-1-1[placeholder='0.00']")
      refute has_element?(view, "#payment-amount-1-1[value]")
      refute has_element?(view, "#cost-item-1-2 [id^='payment-history-']")
    end

    test "estado vazio não confunde previsão com pagamento", %{conn: conn} do
      view =
        component(conn, :stage, %{
          stage: hd(Samples.stages()),
          scenario: Samples.scenario("empty")
        })

      assert has_element?(view, "#stage-actual", "R$0.00")
      assert has_element?(view, "#expenses-empty", "Nenhum gasto registrado")
      refute has_element?(view, "[id^='payment-history-'], #stage-over-budget")
    end

    test "alerta depende dos valores e não do nome do cenário", %{conn: conn} do
      stage = hd(Samples.stages())

      for actual <- [Money.new(0), stage.amount] do
        scenario = %{Samples.scenario("over-budget") | actual: actual}
        view = component(conn, :stage, %{stage: stage, scenario: scenario})
        refute has_element?(view, "#stage-over-budget")
      end

      scenario = %{Samples.scenario("filled") | actual: Money.add(stage.amount, Money.new(1))}
      view = component(conn, :stage, %{stage: stage, scenario: scenario})
      assert has_element?(view, "#stage-over-budget[role='alert']", "R$0.01")
    end

    test "gasto acima do previsto mostra excesso e aviso", %{conn: conn} do
      view =
        component(conn, :stage, %{
          stage: hd(Samples.stages()),
          scenario: Samples.scenario("over-budget")
        })

      assert has_element?(view, "#stage-actual", "R$36,000.00")
      assert has_element?(view, "#stage-balance", "R$1,509.66")
      assert has_element?(view, "#stage-over-budget[role='alert']", "R$1,509.66")
      assert has_element?(view, "#item-over-budget-1-1[role='alert']", "R$22,952.00")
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

      assert has_element?(
               view,
               "#expense-description[type='text'][name='description'][placeholder='Ex.: parcela do projeto estrutural']"
             )

      assert has_element?(
               view,
               "#expense-amount[name='amount'][inputmode='decimal'][placeholder='0.00']"
             )

      assert has_element?(view, "#expense-date[type='date'][name='date']")
      assert has_element?(view, "textarea#expense-reason[name='reason']")
      assert has_element?(view, "#expense-save[aria-describedby='expense-save-help']")

      assert has_element?(
               view,
               "#expense-back[href='/planning-preview/stage'][data-phx-link='redirect']"
             )

      assert has_element?(
               view,
               "#expense-cancel[href='/planning-preview/stage'][data-phx-link='redirect']"
             )

      assert has_element?(view, "#preview-notice", "nenhum valor será salvo")
      refute has_element?(view, "form, [phx-change], [phx-submit], dialog")
    end

    test "edição apresenta o lançamento de exemplo com justificativa", %{conn: conn} do
      view =
        component(conn, :expense, %{
          editing?: true,
          expense: hd(Samples.scenario("filled").expenses)
        })

      assert has_element?(view, "#expense-title", "Editar lançamento")

      assert has_element?(
               view,
               "#expense-description[value='Entrada do projeto arquitetônico executivo']"
             )

      assert has_element?(view, "#expense-amount[value='R$12,000.00']")
      assert has_element?(view, "#expense-date[value='2027-01-12']")
      assert has_element?(view, "#expense-reason", "Parcela inicial")
      assert has_element?(view, "#expense-save[disabled]", "Salvar alteração")
    end
  end

  defp component(conn, name, props) do
    props =
      Map.merge(
        %{
          calendar_params: %{},
          project: nil,
          selected_stage: hd(Samples.timeline().stages),
          completed_ids: [],
          progress: Samples.checklist(nil).stage_progress[1],
          stage_progress: Samples.checklist(nil).stage_progress,
          checklist_form: Phoenix.Component.to_form(%{}, as: :checklist),
          date_error: nil,
          date_form: Phoenix.Component.to_form(%{"start_date" => "2027-01-01"}, as: :calendar),
          stage_months: Samples.timeline().stage_months
        },
        props
      )

    props =
      if name == :stage,
        do: Map.put(props, :cost_items, Samples.cost_items(props.stage, props.scenario)),
        else: props

    {:ok, view, _html} =
      live_isolated(conn, ComponentHost,
        session: %{"module" => Components, "component" => name, "props" => props}
      )

    view
  end
end
