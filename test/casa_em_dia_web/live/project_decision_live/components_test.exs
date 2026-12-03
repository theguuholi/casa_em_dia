defmodule CasaEmDiaWeb.ProjectDecisionLive.ComponentsTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  alias CasaEmDia.Decisions.Decision
  alias CasaEmDia.Projects.Project
  alias CasaEmDiaWeb.ComponentHost
  alias CasaEmDiaWeb.ProjectDecisionLive.Components

  setup do
    %{
      project: %Project{
        id: "11111111-1111-4111-8111-111111111111",
        target_months: 12,
        construction_standard: :normal
      },
      references: %{area: Decimal.new("161.00"), land_price: Money.new(20_000_000)},
      decision: %Decision{has_land: true, has_property: true, monthly_rent: Money.new(200_000)},
      comparison: %{
        construction: Money.new(60_000_000),
        renovation: Money.new(40_000_000),
        purchase: Money.new(80_000_000),
        waiting: Money.new(2_400_000),
        recommendation: :renovation
      }
    }
  end

  describe "decision_form/1 — supplied inputs and references" do
    test "renders every field, selected value and readonly source", context do
      form =
        Phoenix.Component.to_form(
          %{
            "ready_price" => "800000.00",
            "monthly_rent" => "2000.00",
            "property_condition" => "good",
            "has_land" => "true",
            "has_property" => "false",
            "tolerance" => "low",
            "management_time" => "true"
          },
          as: :decision
        )

      view =
        component(context.conn, :decision_form, %{
          form: form,
          references: context.references,
          project: context.project,
          status: "Salvo"
        })

      assert has_element?(view, "#decision-status[role=status][aria-live=polite]", "Salvo")

      for {id, value, label} <- [
            {"decision-ready-price", "800000.00", "Valor de imóvel pronto"},
            {"decision-monthly-rent", "2000.00", "Aluguel mensal"}
          ] do
        assert has_element?(view, "input##{id}[value='#{value}'][inputmode=decimal]")
        assert has_element?(view, "label[for='#{id}']", label)
      end

      for {id, value, label} <- [
            {"decision-condition", "good", "Bom"},
            {"decision-has-land", "true", "Sim"},
            {"decision-has-property", "false", "Não"},
            {"decision-tolerance", "low", "Baixa"},
            {"decision-management-time", "true", "Sim"}
          ] do
        assert has_element?(view, "select##{id} option[value='#{value}'][selected]", label)
        assert has_element?(view, "label[for='#{id}']")
      end

      assert has_element?(view, "#reference-area[readonly][value='161.00']")

      assert has_element?(
               view,
               "#reference-land[readonly][value='#{context.references.land_price}']"
             )

      assert has_element?(view, "#land-reference-help", "já cadastrado")

      assert has_element?(
               view,
               "#edit-area-reference[href='/projects/#{context.project.id}/rooms']"
             )

      assert has_element?(
               view,
               "#edit-land-reference[href='/projects/#{context.project.id}/land']"
             )

      assert has_element?(view, "fieldset > p", "12 meses")
      refute has_element?(view, "#decision-form > [role=alert]")
    end

    test "renders missing land and supplied conflict errors", context do
      form =
        Phoenix.Component.to_form(%{},
          as: :decision,
          errors: [
            project_id: {"recarregue a página", []},
            lock_version: {"alterado em outra aba", []}
          ]
        )

      view =
        component(context.conn, :decision_form, %{
          form: form,
          references: %{context.references | land_price: nil},
          project: context.project,
          status: "Alterações não salvas"
        })

      assert has_element?(view, "#land-reference-help", "Cadastre")
      assert has_element?(view, "#reference-land[readonly][placeholder='Não informado']")
      assert has_element?(view, "#decision-status", "Alterações não salvas")
      assert has_element?(view, "#decision-form > p[role=alert]", "recarregue a página")
      assert has_element?(view, "#decision-form > p[role=alert]", "alterado em outra aba")
    end
  end

  describe "path_comparison/1 — supplied comparison presentation" do
    test "renders each path's amount, duration and recommendation", context do
      view =
        component(
          context.conn,
          :path_comparison,
          Map.take(context, [:project, :references, :decision, :comparison])
        )

      for {id, amount} <- [
            {"construction-cost", "R$600,000.00"},
            {"renovation-cost", "R$400,000.00"},
            {"purchase-cost", "R$800,000.00"},
            {"waiting-cost", "R$24,000.00"}
          ] do
        assert has_element?(view, "##{id}", amount)
      end

      assert has_element?(view, "#recommendation-title", "Reformar")
      assert has_element?(view, "#construction-duration", "Aguardando cronograma")
      assert has_element?(view, "#renovation-duration", "Não informado")
      assert has_element?(view, "article[aria-labelledby=purchase-title] strong", "Imediato")

      assert has_element?(
               view,
               "#construction-budget-link[href='/projects/#{context.project.id}/budget']"
             )

      assert has_element?(view, "#land-ownership-note", "não será somado")
      assert has_element?(view, "section[aria-labelledby=waiting-title] p", "12 meses")
      refute has_element?(view, "#missing-land-price")
    end

    test "renders every supplied recommendation without calculating it", context do
      for {value, title} <- [
            construction: "Construir",
            renovation: "Reformar",
            purchase: "Comprar pronto"
          ] do
        props = Map.take(context, [:project, :references, :decision, :comparison])

        view =
          component(context.conn, :path_comparison, %{
            props
            | comparison: %{context.comparison | recommendation: value}
          })

        assert has_element?(view, "#recommendation-title", title)
      end
    end

    test "renders pending amounts and unanswered ownership", context do
      props = Map.take(context, [:project, :references, :decision, :comparison])

      props = %{
        props
        | decision: %Decision{},
          comparison: %{
            construction: nil,
            renovation: nil,
            purchase: nil,
            waiting: nil,
            recommendation: nil
          }
      }

      view = component(context.conn, :path_comparison, props)
      assert has_element?(view, "#recommendation-title", "Recomendação pendente")
      assert has_element?(view, "#construction-cost", "Informe se tem terreno")
      assert has_element?(view, "#renovation-cost", "Informe se tem imóvel")
      assert has_element?(view, "#purchase-cost", "Não informado")
      assert has_element?(view, "#waiting-cost", "Não informado")
      assert has_element?(view, "#land-ownership-note", "Informe se já tem terreno")
    end

    test "renders inapplicable renovation and an immediately visible missing-land warning",
         context do
      props = Map.take(context, [:project, :references, :decision, :comparison])

      props = %{
        props
        | decision: %{context.decision | has_land: false, has_property: false},
          references: %{context.references | land_price: nil},
          comparison: %{context.comparison | renovation: nil}
      }

      view = component(context.conn, :path_comparison, props)
      assert has_element?(view, "#renovation-cost", "Não se aplica")
      assert has_element?(view, "article > #missing-land-price", "não inclui sua compra")
      assert has_element?(view, "#land-ownership-note", "somado ao Orçamento real")
    end
  end

  describe "project_references/1 — project-owned values" do
    test "renders horizon, each standard label and the edit destination", context do
      for {standard, label} <- [low: "Econômico", normal: "Normal", high: "Alto"] do
        view =
          component(context.conn, :project_references, %{
            project: %{context.project | construction_standard: standard}
          })

        assert has_element?(view, "details > summary", "Dados do projeto")
        assert has_element?(view, "dl > div:nth-child(1) > dt", "Prazo para estar morando")
        assert has_element?(view, "dl > div:nth-child(1) > dd", "12 meses")
        assert has_element?(view, "dl > div:nth-child(2) > dt", "Padrão pretendido")
        assert has_element?(view, "dl > div:nth-child(2) > dd", label)

        assert has_element?(
                 view,
                 "#edit-project-reference[href='/projects/#{context.project.id}/edit']"
               )
      end
    end
  end

  defp component(conn, name, props) do
    {:ok, view, _html} =
      live_isolated(conn, ComponentHost,
        session: %{"module" => Components, "component" => name, "props" => props}
      )

    view
  end
end
