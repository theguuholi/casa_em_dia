defmodule CasaEmDiaWeb.ProjectLandLive.FormTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  setup :register_and_log_in_user
  setup %{user: user}, do: %{project: project_fixture(user)}

  describe "mount/3 - initial state" do
    test "given a new dossier, when opening, then six pending checks and a bounded form appear",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")
      assert has_element?(view, "header > div > h1#land-title", "Terreno de Casa Peniel")
      assert has_element?(view, "#analysis-pending")
      assert has_element?(view, "#land_area_m2[required]")

      assert has_element?(
               view,
               "#check-subdivision_approval select option[value='pending'][selected]"
             )

      refute has_element?(view, "#land-save-error")
    end
  end

  describe "handle_params/3 - routes and ownership" do
    test "given no dossier or an existing dossier, when opening the opposite action, then navigation finds the right form",
         ctx do
      assert {:error, {:live_redirect, %{to: new_path}}} =
               live(ctx.conn, ~p"/projects/#{ctx.project}/land/edit")

      assert new_path == ~p"/projects/#{ctx.project}/land/new"
      land_fixture(ctx.user, ctx.project)

      assert {:error, {:live_redirect, %{to: edit_path}}} =
               live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")

      assert edit_path == ~p"/projects/#{ctx.project}/land/edit"
      {:ok, view, _html} = live(ctx.conn, edit_path)
      assert has_element?(view, "#land_area_m2[value='300.0000']")
    end

    test "given foreign or missing projects, when opening either form, then access is rejected",
         ctx do
      other = project_fixture(user_fixture())

      for id <- [other.id, Ecto.UUID.generate(), "invalid"], action <- ["new", "edit"] do
        assert_raise Ecto.NoResultsError, fn ->
          live(ctx.conn, "/projects/#{id}/land/#{action}")
        end
      end
    end

    test "given no login, when opening either form, then authentication is required", ctx do
      for action <- ["new", "edit"] do
        assert {:error, {:redirect, %{to: "/users/log_in"}}} =
                 live(build_conn(), "/projects/#{ctx.project.id}/land/#{action}")
      end
    end

    test "given an open form, when using back, then the dossier page opens", ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")

      result =
        view
        |> element("section[aria-labelledby='land-title'] > div > a", "Voltar ao terreno")
        |> render_click()

      {:ok, show, _html} = follow_redirect(result, ctx.conn)
      assert has_element?(show, "#land-empty")
    end
  end

  describe "handle_params/3 - URL steps and retained form" do
    test "given direct step URLs, when opening, then only the requested panel is visible", ctx do
      for step <- ~w(terreno valores documentos revisao) do
        {:ok, view, _html} =
          live(ctx.conn, ~p"/projects/#{ctx.project}/land/new?#{%{etapa: step}}")

        assert has_element?(view, "#step-#{step}:not([hidden])")
        assert has_element?(view, "#navigate-#{step}[aria-current='step']")

        for other <- ~w(terreno valores documentos revisao) -- [step] do
          assert has_element?(view, "#step-#{other}[hidden]")
        end
      end

      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new?etapa=invalid")
      assert has_element?(view, "#step-terreno:not([hidden])")
    end

    test "given unsaved values, when patching back and forward, then the parent keeps the form",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new?etapa=valores")

      view
      |> form("#land-form", land: land_attributes(%{asking_price: "321.000,12"}))
      |> render_change()

      render_patch(view, ~p"/projects/#{ctx.project}/land/new?etapa=documentos")
      render_patch(view, ~p"/projects/#{ctx.project}/land/new?etapa=valores")
      assert has_element?(view, "#land_asking_price[value='321.000,12']")
      assert has_element?(view, "#land_area_m2[value='300']")
      assert has_element?(view, "#land-total", "R$ 321.000,12")
    end

    test "given a draft, when changing parent project, then data is reset and foreign access is rejected",
         ctx do
      other = project_fixture(ctx.user, %{name: "Outro projeto"})
      foreign = project_fixture(user_fixture())
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")
      view |> form("#land-form", land: %{area_m2: "301"}) |> render_change()
      render_patch(view, ~p"/projects/#{other}/land/new?etapa=terreno")
      assert has_element?(view, "#land-title", "Outro projeto")
      refute has_element?(view, "#land_area_m2[value='301']")

      assert_raise Ecto.NoResultsError, fn ->
        live(ctx.conn, ~p"/projects/#{foreign}/land/new?etapa=valores")
      end
    end
  end

  describe "handle_event/3 - step submission" do
    test "given a value typed before blur, when continuing, then the submit captures it before patching",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new?etapa=valores")

      view
      |> form("#land-form", land: land_attributes(%{asking_price: "310.000,12"}))
      |> put_submitter("#next-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{ctx.project}/land/new?etapa=documentos")
      assert has_element?(view, "#land-total", "R$ 310.000,12")
      assert has_element?(view, "#step-documentos:not([hidden])")

      view
      |> form("#land-form",
        land: %{checks: %{"0" => %{answer: "yes", notes: "Consulta realizada"}}}
      )
      |> put_submitter("#previous-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{ctx.project}/land/new?etapa=valores")
      assert has_element?(view, "#land_asking_price[value='310.000,12']")
      assert has_element?(view, "#check-subdivision_approval textarea", "Consulta realizada")
      view |> form("#land-form") |> put_submitter("#navigate-revisao") |> render_submit()
      assert_patch(view, ~p"/projects/#{ctx.project}/land/new?etapa=revisao")
      assert has_element?(view, "#save-land", "Salvar terreno")
    end

    test "given invalid step data, when changing steps and saving, then errors route back to their panel",
         ctx do
      land_fixture(ctx.user, ctx.project)
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/edit?etapa=valores")

      view
      |> form("#land-form", land: %{asking_price: "abc"})
      |> put_submitter("#next-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{ctx.project}/land/edit?etapa=documentos")
      assert has_element?(view, "#analysis-pending")
      view |> form("#land-form") |> render_submit()
      assert_patch(view, ~p"/projects/#{ctx.project}/land/edit?etapa=valores")
      assert has_element?(view, "#step-valores:not([hidden])")
      assert has_element?(view, "#land_asking_price[value='abc']")

      view
      |> form("#land-form",
        land: %{
          asking_price: "300.000,00",
          checks: %{"0" => %{notes: String.duplicate("x", 2001)}}
        }
      )
      |> render_submit()

      assert_patch(view, ~p"/projects/#{ctx.project}/land/edit?etapa=documentos")
      assert has_element?(view, "#step-documentos:not([hidden]) details[open]")
    end

    test "given complete answers, when finishing all steps, then the saved dashboard confirms its status",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")
      checks = Map.new(0..5, &{to_string(&1), %{answer: "yes"}})

      view
      |> form("#land-form", land: land_attributes(%{checks: checks}))
      |> put_submitter("#navigate-revisao")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{ctx.project}/land/new?etapa=revisao")
      assert has_element?(view, "#land-status", "Sem alertas identificados")
      assert has_element?(view, "#diagnosis-mode", "Em edição")
      result = view |> form("#land-form") |> render_submit()
      {:ok, show, _html} = follow_redirect(result, ctx.conn)
      assert has_element?(show, "#land-status", "Terreno seguro")
      assert has_element?(show, "#diagnosis-mode", "Diagnóstico salvo")
      assert has_element?(show, "#flash-info", "Terreno e diagnóstico salvos.")
      assert has_element?(show, "#saved-land-information > summary", "Consultar informações")
    end
  end

  describe "handle_event/3 - validate" do
    test "given localized money inputs, when validating and saving, then cents and Brazilian formatting are preserved",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")

      for field <-
            ~w(asking_price market_reference_price construction_base_estimate infrastructure_estimate) do
        assert has_element?(
                 view,
                 "#land_#{field}[type='text'][inputmode='decimal'][phx-debounce='blur']"
               )
      end

      view |> form("#land-form", land: %{asking_price: "12x"}) |> render_change()
      assert has_element?(view, "#land_asking_price[value='12x']")

      assert has_element?(
               view,
               "#land-form div:has(> input#land_asking_price) p",
               "informe um valor em reais"
             )

      result =
        view
        |> form("#land-form",
          land:
            land_attributes(%{asking_price: "320.000,12", market_reference_price: "350.000,00"})
        )
        |> render_submit()

      {:ok, show, _html} = follow_redirect(result, ctx.conn)
      assert has_element?(show, "#land-details dd", "R$ 320.000,12")
      assert has_element?(show, "#land-analysis dd", "R$ 29.999,88")
      result = show |> element("#edit-land", "Editar terreno") |> render_click()
      {:ok, edit, _html} = follow_redirect(result, ctx.conn)
      assert has_element?(edit, "#land_asking_price[value='320.000,12']")
      edit |> form("#land-form", land: %{asking_price: ""}) |> render_change()
      assert has_element?(edit, "#land_asking_price[value='']")
    end

    test "given the spreadsheet example, when filling values, then estimates update without navigation",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")
      view |> form("#land-form", land: land_attributes()) |> render_change()
      refute has_element?(view, "#analysis-pending")
      assert has_element?(view, "#land-analysis dd", "6,3")
      assert has_element?(view, "#land-analysis dd", "R$ 300.000,00")
      assert has_element?(view, "#land-analysis dd", "R$ 20.000,00")
      view |> form("#land-form", land: %{area_m2: "0"}) |> render_change()
      assert has_element?(view, "#analysis-pending")

      assert has_element?(
               view,
               "#land-form div:has(> input#land_area_m2) p",
               "must be greater than"
             )
    end

    test "given complete inputs, when changing risk factors, then the calculated diagnosis follows the model",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")
      checks = Map.new(0..5, &{to_string(&1), %{answer: "yes"}})

      attrs =
        land_attributes(%{
          checks: checks,
          infrastructure_estimate: "",
          construction_base_estimate: ""
        })

      view |> form("#land-form", land: attrs) |> render_change()
      assert has_element?(view, "#land-analysis-title", "Diagnóstico do terreno")
      assert has_element?(view, "#land-analysis dd", "Baixo")
      assert has_element?(view, "#land-analysis dd", "Neutro")
      assert has_element?(view, "#land-analysis dd", "R$ 300.000,00")
      assert has_element?(view, "#land-analysis dd", "R$ 20.000,00")
      assert has_element?(view, "#land-analysis dd", "Terreno seguro — classificação da planilha")
      assert has_element?(view, "#land-applicability", "construção em terreno próprio")

      view
      |> form("#land-form", land: %{solar_orientation: "west", asking_price: "330000"})
      |> render_change()

      assert has_element?(view, "#land-analysis dd", "Risco alto — fachada oeste")

      assert has_element?(
               view,
               "#land-analysis dd",
               "custo de implantação supera o valor de mercado"
             )

      view
      |> form("#land-form", land: %{individual_registration: "no", solar_orientation: "north"})
      |> render_change()

      assert has_element?(view, "#land-analysis dd", "Favorável — boa captação solar de inverno")
      assert has_element?(view, "#land-analysis dd", "sem matrícula individualizada")
      result = view |> form("#land-form", land: %{slope_percent: "30"}) |> render_submit()
      {:ok, show, _html} = follow_redirect(result, ctx.conn)

      assert has_element?(
               show,
               "#land-analysis dd",
               "Terreno inviável — declividade a partir de 30% (regra da planilha)"
             )

      assert has_element?(show, "#land-analysis dt", "Percentual de contenção/terraplenagem (%)")
      assert has_element?(show, "#land-analysis dd", "Aguardando informação")
      assert has_element?(show, "#land-applicability", "construção em terreno próprio")
    end

    test "given a documentary answer, when changing it, then the preview shows a negative check",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")

      view
      |> form("#land-form",
        land: %{area_m2: "300", checks: %{"0" => %{answer: "no", notes: "Pedir documento"}}}
      )
      |> render_change()

      assert has_element?(view, "#land-analysis dd", "1 verificações precisam de atenção.")
      assert has_element?(view, "#check-subdivision_approval textarea", "Pedir documento")
    end
  end

  describe "handle_event/3 - save new" do
    test "given valid data, when saving, then details and success flash appear", ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")
      result = view |> form("#land-form", land: land_attributes()) |> render_submit()
      {:ok, show, _html} = follow_redirect(result, ctx.conn, ~p"/projects/#{ctx.project}/land")
      assert has_element?(show, "#flash-info", "Terreno e diagnóstico salvos.")
      assert has_element?(show, "#land-details dd", "Condomínio")
      assert has_element?(show, "#land-analysis dd", "R$ 300.000,00")
    end

    test "given an empty area, when submitting, then its validation error appears", ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")
      view |> form("#land-form", land: %{area_m2: ""}) |> render_submit()
      assert has_element?(view, "#land-form div:has(> input#land_area_m2) p", "can't be blank")
    end

    test "given another tab created the dossier, when saving, then duplication is explained",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/new")
      land_fixture(ctx.user, ctx.project)
      view |> form("#land-form", land: land_attributes()) |> render_submit()
      assert has_element?(view, "#land-save-error", "este projeto já possui uma ficha de terreno")
    end
  end

  describe "handle_event/3 - save edit" do
    setup %{user: user, project: project} do
      %{land: land_fixture(user, project)}
    end

    test "given existing data, when editing a check and cost, then saved values and audit time appear",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/edit")

      result =
        view
        |> form("#land-form",
          land: %{
            asking_price: "290000",
            checks: %{"0" => %{answer: "yes", notes: "Certidão consultada"}}
          }
        )
        |> render_submit()

      {:ok, show, _html} = follow_redirect(result, ctx.conn)
      assert has_element?(show, "#flash-info", "Terreno e diagnóstico salvos.")
      assert has_element?(show, "#land-details dd", "R$ 290.000,00")
      assert has_element?(show, "#land-checklist > ul > li > p", "Certidão consultada")
      assert has_element?(show, "#land-checklist time[datetime]")
    end

    test "given an invalid cost, when editing, then the form shows errors and preserves input",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/edit")
      view |> form("#land-form", land: %{asking_price: "-1"}) |> render_submit()
      assert has_element?(view, "#land_asking_price[value='-1,00']")

      assert has_element?(
               view,
               "#land-form div:has(> input#land_asking_price) p",
               "must be greater than"
             )
    end
  end
end
