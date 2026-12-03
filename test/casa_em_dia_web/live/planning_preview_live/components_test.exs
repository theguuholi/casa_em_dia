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

      assert has_element?(view, "#parallel-title", "O que acontece em paralelo")
      assert has_element?(view, "#parallel-help", "responsável técnico")
      assert has_element?(view, "#parallel-june dt", "Junho / 2027 · duas frentes")

      assert has_element?(
               view,
               "#parallel-june dd",
               "Estrutura, alvenaria e cobertura + Instalações"
             )

      assert has_element?(view, "#parallel-june dd", "ambientes liberados")
      assert has_element?(view, "#parallel-july dt", "Julho / 2027 · duas frentes")

      assert has_element?(
               view,
               "#parallel-july dd",
               "Instalações + Reboco, contrapiso e impermeabilização"
             )

      assert has_element?(view, "#parallel-july dd", "conferidas e testadas")
      assert has_element?(view, "#parallel-cost-note", "Não são despesas adicionais")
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

      assert has_element?(view, "#cash-title", "Quanto reservar em cada mês")
      assert has_element?(view, "section > p", "Terreno não incluído")

      for {month, index} <- Enum.with_index(props.months, 1) do
        assert has_element?(view, "#preview-months > div:nth-child(#{index}) > dt", month.label)

        assert has_element?(
                 view,
                 "#preview-months > div:nth-child(#{index}) > dd",
                 to_string(month.amount)
               )
      end

      for stage <- props.stages do
        assert has_element?(view, "#preview-stage-#{stage.id} h3", stage.name)

        assert has_element?(
                 view,
                 "#stage-complete-#{stage.id}[type='button'][aria-pressed='false']"
               )

        assert has_element?(
                 view,
                 "#stage-complete-#{stage.id}",
                 "Concluir etapa"
               )

        assert has_element?(view, "#stage-complete-#{stage.id}", "Concluir etapa")
        assert has_element?(view, "#preview-stage-#{stage.id}", to_string(stage.amount))
        assert has_element?(view, "#preview-stage-#{stage.id}", stage.period)
        assert has_element?(view, "#preview-stage-#{stage.id} span.#{stage.icon}")

        assert has_element?(
                 view,
                 "#preview-stage-#{stage.id} [aria-hidden='true'] > div[style='#{stage.bar_style}']"
               )
      end

      assert has_element?(view, "#preview-stage-link[href='/planning-preview/stage']")
      assert has_element?(view, "#preview-months > div:nth-child(6)", "R$91,974.23")
      assert has_element?(view, "form#preview-calendar input[type='date']")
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
        row = "#stage-items > div:nth-child(#{index})"
        assert has_element?(view, row <> " dt strong", item.name)
        assert has_element?(view, row <> " dd", to_string(item.amount))
        assert has_element?(view, row <> " small", item.scope)
      end

      assert has_element?(view, "#stage-title", stage.name)
      assert has_element?(view, "#preview-notice", "sem persistência")
      assert has_element?(view, "#preview-back[data-phx-link='redirect']")
      assert has_element?(view, "#expenses-title", "Gastos registrados")

      assert has_element?(
               view,
               "#expense-example h3",
               "Entrada do projeto arquitetônico executivo"
             )

      assert has_element?(view, "#expense-example strong", "R$12,000.00")
      assert has_element?(view, "#expense-example p", "2027-01-12")

      for {state, label} <- [
            {"filled", "Com gastos"},
            {"empty", "Sem gastos"},
            {"over-budget", "Acima do previsto"}
          ] do
        assert has_element?(
                 view,
                 "#preview-state-#{state}[href='/planning-preview/stage?state=#{state}'][data-phx-link='patch']",
                 label
               )
      end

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
      assert has_element?(view, "aside dl dd", "R$17,245.17")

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
          stage: hd(Samples.stages()),
          scenario: Samples.scenario("empty")
        })

      assert has_element?(view, "#stage-actual", "R$0.00")
      assert has_element?(view, "#expenses-empty", "Nenhum gasto registrado")
      refute has_element?(view, "#expense-example")
    end

    test "gasto acima do previsto mostra excesso e aviso", %{conn: conn} do
      view =
        component(conn, :stage, %{
          stage: hd(Samples.stages()),
          scenario: Samples.scenario("over-budget")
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
          completed_ids: [],
          duration_form: Phoenix.Component.to_form(%{"project_months" => 2}, as: :duration),
          date_error: nil,
          date_form: Phoenix.Component.to_form(%{"start_date" => "2027-01-01"}, as: :calendar),
          stage_months: Enum.take(Samples.timeline().months, 2)
        },
        props
      )

    {:ok, view, _html} =
      live_isolated(conn, ComponentHost,
        session: %{"module" => Components, "component" => name, "props" => props}
      )

    view
  end
end
