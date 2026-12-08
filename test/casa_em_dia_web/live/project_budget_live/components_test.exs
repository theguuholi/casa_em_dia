defmodule CasaEmDiaWeb.ProjectBudgetLive.ComponentsTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest

  alias CasaEmDia.Geography.{City, State}
  alias CasaEmDia.Projects.Project

  alias CasaEmDiaWeb.ComponentHost

  setup do
    project = %Project{
      id: "11111111-1111-4111-8111-111111111111",
      available_capital: Money.new(80_000_000),
      construction_standard: :normal,
      city: %City{state: %State{name: "São Paulo", abbreviation: "SP"}}
    }

    # Deliberately supplied output values: these tests exercise rendering, not formulas.
    estimate = %{
      mode: :reference,
      area: Decimal.new("161.00"),
      cub: Money.new(260_974),
      finish_factor: Decimal.new("1.2"),
      base: Decimal.new("50420176.8"),
      fees: Decimal.new("1288000"),
      foundation: Decimal.new("3025210.608"),
      legal: Decimal.new("2016807.072"),
      subtotal: Decimal.new("56750194.48"),
      reserve_percent: Decimal.new("13.5"),
      reserve: Decimal.new("7661276.2548"),
      total: Decimal.new("64411470.7348"),
      difference: Decimal.new("15588529.2652"),
      sufficient?: true
    }

    %{project: project, estimate: estimate}
  end

  describe "budget_summary/1 — rendered financial summary" do
    test "shows the supplied total, capital, difference and edit link", context do
      view = component(context.conn, :budget_summary, Map.take(context, [:project, :estimate]))

      assert has_element?(
               view,
               "section[aria-label='Resumo do orçamento'] #budget-total",
               "R$644,114.71"
             )

      assert has_element?(view, "#budget-capital", "R$800,000.00")
      assert has_element?(view, "#budget-difference", "R$155,885.29")
      assert has_element?(view, "#budget-situation", "Capital suficiente")

      assert has_element?(
               view,
               "a#budget-edit-capital[href='/projects/#{context.project.id}/edit']",
               "Editar em Dados do projeto"
             )

      refute has_element?(view, "#budget-form")
    end

    test "compact summary preserves values and navigation without an editor", context do
      props = context |> Map.take([:project, :estimate]) |> Map.put(:compact, true)
      view = component(context.conn, :budget_summary, props)
      assert has_element?(view, "#budget-total", "R$644,114.71")
      assert has_element?(view, "#budget-capital", "R$800,000.00")
      assert has_element?(view, "#budget-difference", "R$155,885.29")

      assert has_element?(
               view,
               "#budget-edit-capital[href='/projects/#{context.project.id}/edit']"
             )

      refute has_element?(view, "form, dialog")
    end

    test "shows an absolute shortfall while preserving the negative difference", context do
      estimate = %{context.estimate | difference: Decimal.new(-123_456), sufficient?: false}

      view =
        component(context.conn, :budget_summary, %{project: context.project, estimate: estimate})

      assert has_element?(view, "#budget-difference", to_string(Money.new(-123_456)))
      assert has_element?(view, "#budget-situation", "Faltam R$1,234.56")
    end

    test "shows missing capital separately from zero", context do
      project = %{context.project | available_capital: nil}
      estimate = %{context.estimate | difference: nil, sufficient?: nil}
      view = component(context.conn, :budget_summary, %{project: project, estimate: estimate})

      assert has_element?(view, "#budget-capital", "Não informado")
      assert has_element?(view, "#budget-difference", "Aguardando capital")
      assert has_element?(view, "#budget-situation", "Informe o capital")
    end

    test "renders zero capital and a zero difference as monetary values", context do
      project = %{context.project | available_capital: Money.new(0)}
      estimate = %{context.estimate | total: Decimal.new(0), difference: Decimal.new(0)}
      view = component(context.conn, :budget_summary, %{project: project, estimate: estimate})

      assert has_element?(view, "#budget-total", "R$0.00")
      assert has_element?(view, "#budget-capital", "R$0.00")
      assert has_element?(view, "#budget-difference", "R$0.00")
      assert has_element?(view, "#budget-situation", "Capital suficiente")
    end
  end

  describe "budget_sources/1 — rendered source references" do
    test "pairs every source label with its supplied value and editing destination", context do
      view = component(context.conn, :budget_sources, Map.take(context, [:project, :estimate]))

      # section > dl > div > dt + dd, followed by the source's link or explanation.
      assert has_element?(view, "dl > div:has(> #budget-area) > dt", "Área construída")
      assert has_element?(view, "dl > div > dd#budget-area", "161.00 m²")

      assert has_element?(
               view,
               "#budget-edit-area[href='/projects/#{context.project.id}/rooms']",
               "Editar em Ambientes"
             )

      assert has_element?(
               view,
               "dl > div:has(> #budget-state) > dt",
               "Estado e padrão pretendido"
             )

      assert has_element?(view, "dd#budget-state", "São Paulo · Normal")

      assert has_element?(
               view,
               "#budget-edit-project[href='/projects/#{context.project.id}/edit']",
               "Editar no projeto"
             )

      assert has_element?(
               view,
               "dl > div:has(> #budget-cub) > dt",
               "Referência da planilha (R$/m²)"
             )

      assert has_element?(view, "dd#budget-cub", "R$2,609.74/m²")
      assert has_element?(view, "dl > div:has(> #budget-cub) > p", "Referência da planilha")
      assert has_element?(view, "dl > div:has(> #budget-finish) > dt", "Fator de acabamento")
      assert has_element?(view, "dd#budget-finish", "1.2×")
      refute has_element?(view, "#budget-national-reference")
      refute has_element?(view, "input")
    end

    test "renders each construction standard label", context do
      for {standard, label} <- [low: "Econômico", normal: "Normal", high: "Alto"] do
        project = %{context.project | construction_standard: standard}

        view =
          component(context.conn, :budget_sources, %{project: project, estimate: context.estimate})

        assert has_element?(view, "#budget-state", "São Paulo · #{label}")
      end
    end

    test "shows the national reference notice only outside SP and SC", context do
      for {abbreviation, name, national?} <- [
            {"SP", "São Paulo", false},
            {"SC", "Santa Catarina", false},
            {"MG", "Minas Gerais", true}
          ] do
        project = %{
          context.project
          | city: %City{state: %State{name: name, abbreviation: abbreviation}}
        }

        view =
          component(context.conn, :budget_sources, %{project: project, estimate: context.estimate})

        assert has_element?(view, "#budget-state", name)
        assert has_element?(view, "#budget-national-reference", "Média Nacional") == national?
      end
    end
  end

  describe "cost_breakdown/1 — rendered cost rows" do
    test "renders each label and amount in the same definition-list row", context do
      view = component(context.conn, :cost_breakdown, %{estimate: context.estimate})

      for {id, label, value} <- [
            {"budget-base", "Custo base da construção", "R$504,201.77"},
            {"budget-fees", "Honorários de projeto", "R$12,880.00"},
            {"budget-foundation", "Fundação especial", "R$30,252.11"},
            {"budget-legal", "Taxas legais e regularização", "R$20,168.07"},
            {"budget-subtotal", "Base da obra antes da reserva", "R$567,501.94"},
            {"budget-reserve", "Reserva técnica", "R$76,612.77"}
          ] do
        assert has_element?(view, "dl > div:has(> dd##{id}) > dt", label)
        assert has_element?(view, "dl > div > dd##{id}", value)
      end

      refute has_element?(view, "dl > div:nth-child(7)")
      assert has_element?(view, "#budget-reserve-percent", "13.5%")
      assert has_element?(view, "dt:has(#budget-reserve-percent) small", "sobre o subtotal")
      assert has_element?(view, "details > summary", "Por que incluir a reserva?")
      assert has_element?(view, "details > p", "imprevisto")
    end
  end

  describe "budget_form/1 — rendered fields and messages" do
    test "renders field values, labels, numeric bounds and readonly reserve", context do
      view =
        component(context.conn, :budget_form, %{
          form: budget_form(),
          estimate: context.estimate,
          status: "Salvo"
        })

      assert has_element?(view, "form#budget-form")
      assert has_element?(view, "#budget-save-status[role=status][aria-live=polite]", "Salvo")
      assert has_element?(view, "label[for=budget-fee-input]", "Honorários de projeto (R$/m²)")

      assert has_element?(
               view,
               "input#budget-fee-input[name='budget[fee_per_m2]'][value='80.00'][inputmode=decimal]"
             )

      assert has_element?(view, "label[for=budget-foundation-input]", "Fundação especial")

      assert has_element?(
               view,
               "input#budget-foundation-input[type=number][value='6'][min='0'][max='100'][step='0.0001']"
             )

      assert has_element?(view, "label[for=budget-legal-input]", "Taxas legais e regularização")

      assert has_element?(
               view,
               "input#budget-legal-input[type=number][value='4'][min='0'][max='100'][step='0.0001']"
             )

      assert has_element?(
               view,
               "#budget-work-type option[value=new_construction][selected]",
               "Construção nova"
             )

      assert has_element?(view, "#budget-work-type option[value=renovation]", "Reforma")
      assert has_element?(view, "select#budget-property-age[disabled]")

      assert has_element?(
               view,
               "#budget-property-age option[value=not_applicable][selected]",
               "Não se aplica"
             )

      assert has_element?(view, "#budget-property-age option[value=up_to_20]", "Até 20 anos")
      assert has_element?(view, "#budget-property-age option[value=over_20]", "Acima de 20 anos")
      assert has_element?(view, "input#budget-reserve-reference[readonly][value='13.5']")
      refute has_element?(view, "#budget-form > [role=alert]")
    end

    test "renders renovation age enabled with the supplied selection", context do
      form = budget_form(%{"work_type" => "renovation", "property_age" => "over_20"})

      view =
        component(context.conn, :budget_form, %{
          form: form,
          estimate: %{context.estimate | reserve_percent: Decimal.new("22.5")},
          status: "Salvo"
        })

      assert has_element?(view, "#budget-work-type option[value=renovation][selected]")
      assert has_element?(view, "select#budget-property-age:not([disabled])")
      assert has_element?(view, "#budget-property-age option[value=over_20][selected]")
      assert has_element?(view, "#budget-reserve-reference[readonly][value='22.5']")
    end

    test "renders supplied form errors without submitting or validating", context do
      form =
        budget_form(%{},
          project_id: {"recarregue a página", []},
          lock_version: {"alterado em outra aba", []}
        )

      view =
        component(context.conn, :budget_form, %{
          form: form,
          estimate: context.estimate,
          status: "Alterações não salvas"
        })

      assert has_element?(view, "#budget-save-status", "Alterações não salvas")
      assert has_element?(view, "#budget-form > p[role=alert]", "recarregue a página")
      assert has_element?(view, "#budget-form > p[role=alert]", "alterado em outra aba")
    end
  end

  defp component(conn, name, props) do
    {:ok, view, _html} =
      live_isolated(conn, ComponentHost,
        session: %{
          "module" => CasaEmDiaWeb.ProjectBudgetLive.Components,
          "component" => name,
          "props" => props
        }
      )

    view
  end

  defp budget_form(overrides \\ %{}, errors \\ []) do
    %{
      "calculation_mode" => "reference",
      "fee_per_m2" => "80.00",
      "foundation_percent" => "6",
      "legal_percent" => "4",
      "work_type" => "new_construction",
      "property_age" => "not_applicable"
    }
    |> Map.merge(overrides)
    |> Phoenix.Component.to_form(as: :budget, errors: errors)
  end
end
