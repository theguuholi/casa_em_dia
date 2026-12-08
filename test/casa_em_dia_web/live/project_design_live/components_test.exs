defmodule CasaEmDiaWeb.ProjectDesignLive.ComponentsTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  alias CasaEmDiaWeb.ProjectDesignLive.Components

  describe "financial_summary/1 - totais" do
    test "totais mantêm os significados e usam a quantidade real de itens", %{conn: conn} do
      view =
        component(conn, :financial_summary, %{
          summary: %{
            planned_total: "R$100",
            actual: "R$40",
            contracted_total: "R$80",
            contracted_count: 1,
            items: [:one, :two]
          }
        })

      assert has_element?(view, "dl > div > dt", "Total previsto da etapa")
      assert has_element?(view, "#design-planned", "R$100")
      assert has_element?(view, "#design-actual", "R$40")
      assert has_element?(view, "#design-contracted", "R$80")
      assert has_element?(view, "dl dd", "1 de 2 itens com valor informado.")
    end
  end

  describe "stage_progress/1 - progresso e próxima conferência" do
    test "progresso mostra próxima conferência e conclusão sem total fixo", %{conn: conn} do
      summary = %{
        completed_count: 1,
        completed?: false,
        items: [:one, :two],
        next_item: %{name: "Estrutural", progress: %{next: %{label: "Detalhamento"}}}
      }

      view = component(conn, :stage_progress, %{summary: summary})
      assert has_element?(view, "#design-progress", "Projetos em andamento · 1/2")
      assert has_element?(view, "#design-next", "Estrutural · Detalhamento")

      done =
        component(conn, :stage_progress, %{
          summary: %{summary | completed_count: 2, completed?: true, next_item: nil}
        })

      assert has_element?(done, "#design-progress", "Etapa concluída · 2/2")
      refute has_element?(done, "#design-next")
    end
  end

  describe "legacy_checklist/1 - histórico" do
    test "histórico mostra apenas conferências marcadas", %{conn: conn} do
      props = %{
        checks: [%{key: "one", label: "Marcada"}, %{key: "two", label: "Pendente"}],
        checked: ["one"]
      }

      view = component(conn, :legacy_checklist, props)
      assert has_element?(view, "#legacy-checklist li", "Marcada")
      refute has_element?(view, "#legacy-checklist li", "Pendente")
      empty = component(conn, :legacy_checklist, %{props | checked: []})
      refute has_element?(empty, "#legacy-checklist")
    end
  end

  describe "item_header/1 - status e expansão" do
    test "status, valores, alerta e expansão preservam o calendário", %{conn: conn} do
      for {count, complete?, contracted, label} <- [
            {0, false, nil, "A contratar"},
            {0, false, "R$90", "Em desenvolvimento"},
            {1, false, nil, "Em conferência"},
            {2, true, "R$90", "Concluído"}
          ] do
        item = %{
          key: "architecture",
          name: "Arquitetônico",
          planned: "R$100",
          actual: "R$120",
          excess: "R$20",
          agreement: %{contracted: contracted},
          progress: %{count: count, complete?: complete?, tasks: [:one, :two]}
        }

        props = %{
          item: item,
          project: %CasaEmDia.Projects.Project{id: "project-id"},
          query: %{"item" => "architecture", "tab" => "delivery", "start_date" => "2026-11-01"},
          expanded: false
        }

        view = component(conn, :item_header, props)
        assert has_element?(view, "#status-architecture", label)
        assert has_element?(view, "#planned-architecture", "R$100")
        assert has_element?(view, "#actual-architecture", "R$120")
        assert has_element?(view, "#excess-architecture[role='alert']", "R$20")

        assert has_element?(
                 view,
                 "#toggle-architecture[aria-expanded='false'][href*='start_date=2026-11-01'][href*='item=architecture']",
                 "Abrir"
               )

        expanded =
          component(conn, :item_header, %{props | expanded: true, item: %{item | excess: nil}})

        assert has_element?(
                 expanded,
                 "#toggle-architecture[aria-expanded='true'][href*='item=none']",
                 "Recolher"
               )

        refute has_element?(expanded, "#excess-architecture")
      end
    end
  end

  describe "item_tabs/1 - navegação" do
    test "abas exibem seleção e links com o item e calendário", %{conn: conn} do
      view =
        component(conn, :item_tabs, %{
          item: %{key: "architecture", name: "Arquitetônico"},
          project: %CasaEmDia.Projects.Project{id: "project-id"},
          query: %{"item" => "architecture", "start_date" => "2026-11-01"},
          active_tab: "delivery"
        })

      assert has_element?(view, "nav[aria-label='Informações de Arquitetônico']")

      for {tab, label} <- [
            {"before", "Antes de contratar"},
            {"delivery", "Conferir entrega"},
            {"payments", "Pagamentos"}
          ] do
        assert has_element?(
                 view,
                 "#tab-architecture-#{tab}[href*='tab=#{tab}'][href*='item=architecture'][href*='start_date=2026-11-01']",
                 label
               )
      end

      assert has_element?(view, "#tab-architecture-delivery[aria-current='page']")
      refute has_element?(view, "#tab-architecture-before[aria-current]")
    end
  end

  defp component(conn, name, props) do
    {:ok, view, _} =
      live_isolated(conn, CasaEmDiaWeb.ComponentHost,
        session: %{"module" => Components, "component" => name, "props" => props}
      )

    view
  end
end
