defmodule CasaEmDiaWeb.ProjectLandLive.FormTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  setup :register_and_log_in_user
  setup %{user: user}, do: %{project: project_fixture(user)}

  describe "Cadastro do terreno" do
    test "ao percorrer as etapas, encontro os dados e as verificações do terreno",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/new")

      for field <-
            ~w(area_m2 slope_percent network_available individual_registration property_type solar_orientation) do
        assert has_element?(view, "#land_#{field}")
      end

      for field <-
            ~w(water_availability sewage_availability containment_rate construction_base_estimate market_reference_date market_reference_source notes) do
        refute has_element?(view, "#land_#{field}")
      end

      refute has_element?(view, "#land-form textarea")
      refute has_element?(view, "#land-form option[value=not_applicable]")
      refute has_element?(view, "#land_property_type option[value=urban]")
      refute has_element?(view, "#land_property_type option[value=rural]")
      assert has_element?(view, "#land_property_type option[value=subdivision]", "Loteamento")

      assert has_element?(
               view,
               "#land_property_type option[value=traditional_neighborhood]",
               "Bairro tradicional"
             )

      view
      |> form("#land-form")
      |> put_submitter("#navigate-2")
      |> render_submit()

      for field <- ~w(asking_price market_reference_price infrastructure_estimate) do
        assert has_element?(view, "#land_#{field}")
      end

      view
      |> form("#land-form")
      |> put_submitter("#navigate-3")
      |> render_submit()

      assert has_element?(
               view,
               "#check-environmental_restrictions label",
               "Terreno fora de Área de Preservação Permanente (APP)?"
             )

      assert has_element?(
               view,
               "#check-seller_records label",
               "Vendedor sem pendências judiciais relevantes?"
             )

      assert has_element?(
               view,
               "#check-subdivision_approval label",
               "Loteamento aprovado pela prefeitura?"
             )
    end

    test "ao iniciar o cadastro, vejo os dados obrigatórios e as verificações pendentes",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/new")
      assert has_element?(view, "header > div > h1#land-title", "Terreno de Casa Peniel")
      assert has_element?(view, "#analysis-pending")
      assert has_element?(view, "#land_area_m2[required]")

      view
      |> form("#land-form")
      |> put_submitter("#navigate-3")
      |> render_submit()

      assert has_element?(
               view,
               "#check-subdivision_approval select option[value='pending'][selected]"
             )

      refute has_element?(view, "#land-save-error")
    end
  end

  describe "Acesso ao terreno do projeto" do
    test "ao acessar a ação incorreta, sou encaminhado para cadastrar ou editar",
         %{conn: conn, project: project, user: user} do
      assert {:error, {:live_redirect, %{to: new_path}}} =
               live(conn, ~p"/projects/#{project}/land/edit")

      assert new_path == ~p"/projects/#{project}/land/new"
      land_fixture(user, project)

      assert {:error, {:live_redirect, %{to: edit_path}}} =
               live(conn, ~p"/projects/#{project}/land/new")

      assert edit_path == ~p"/projects/#{project}/land/edit"
      {:ok, view, _html} = live(conn, edit_path)
      assert has_element?(view, "#land_area_m2[value='300.0000']")
    end

    test "não consigo cadastrar ou editar o terreno de outro usuário ou projeto inexistente",
         %{conn: conn} do
      other = project_fixture(user_fixture())

      for id <- [other.id, Ecto.UUID.generate(), "invalid"], action <- ["new", "edit"] do
        assert_raise Ecto.NoResultsError, fn ->
          live(conn, "/projects/#{id}/land/#{action}")
        end
      end
    end

    test "preciso entrar na conta para cadastrar ou editar", %{project: project} do
      for action <- ["new", "edit"] do
        assert {:error, {:redirect, %{to: "/users/log_in"}}} =
                 live(build_conn(), "/projects/#{project.id}/land/#{action}")
      end
    end

    test "ao clicar em Voltar ao terreno, vejo a consulta do terreno", %{
      conn: conn,
      project: project
    } do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/new")

      result =
        view
        |> element("section[aria-labelledby='land-title'] > div > a", "Voltar ao terreno")
        |> render_click()

      {:ok, show, _html} = follow_redirect(result, conn)
      assert has_element?(show, "#land-empty")
    end
  end

  describe "Navegação entre etapas" do
    test "ao selecionar cada etapa no menu, a URL e o conteúdo acompanham o botão", %{
      conn: conn,
      project: project
    } do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/new")
      assert has_element?(view, "#step-terreno")

      for {step, index} <- Enum.with_index(~w(terreno valores documentos revisao), 1) do
        view
        |> form("#land-form")
        |> put_submitter("#navigate-#{index}")
        |> render_submit()

        assert_patch(view, ~p"/projects/#{project}/land/new?#{%{step: index}}")
        assert has_element?(view, "#step-#{step}")
        assert has_element?(view, "#navigate-#{index}[aria-current='step']")

        for other <- ~w(terreno valores documentos revisao) -- [step] do
          refute has_element?(view, "#step-#{other}")
        end
      end
    end

    test "ao continuar e voltar pelos botões, mantenho os valores ainda não salvos",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/new")

      view
      |> form("#land-form", land: %{area_m2: "300", slope_percent: "2"})
      |> put_submitter("#next-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/new?step=2")
      assert has_element?(view, "#step-valores")

      view
      |> form("#land-form", land: %{asking_price: "321000.12"})
      |> render_change()

      view
      |> form("#land-form")
      |> put_submitter("#next-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/new?step=3")
      assert has_element?(view, "#step-documentos")
      refute has_element?(view, "#step-valores")

      view
      |> form("#land-form")
      |> put_submitter("#previous-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/new?step=2")
      assert has_element?(view, "#step-valores")
      refute has_element?(view, "#step-documentos")
      assert has_element?(view, "#land_asking_price[value='R$321,000.12']")
      assert has_element?(view, "#land-total", "R$321,000.12")
    end

    test "ao trocar o projeto pelo endereço, não carrego o rascunho do projeto anterior",
         %{conn: conn, project: project, user: user} do
      other = project_fixture(user, %{name: "Outro projeto"})
      foreign = project_fixture(user_fixture())
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/new")

      view
      |> form("#land-form", land: %{area_m2: "301"})
      |> render_change()

      # Troca manual do endereço: não há botão entre projetos neste formulário.
      result = render_patch(view, ~p"/projects/#{other}/land/new?step=1")

      {:ok, other_view, _html} =
        follow_redirect(result, conn, ~p"/projects/#{other}/land/new?step=1")

      assert has_element?(other_view, "#land-title", "Outro projeto")
      refute has_element?(other_view, "#land_area_m2[value='301']")

      assert_raise Ecto.NoResultsError, fn ->
        live(conn, ~p"/projects/#{foreign}/land/new?step=2")
      end
    end
  end

  describe "Preenchimento e correção de erros" do
    test "ao continuar sem sair do campo, o valor digitado acompanha a navegação",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/new")

      view
      |> form("#land-form", land: %{area_m2: "300", slope_percent: "2"})
      |> put_submitter("#next-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/new?step=2")
      assert has_element?(view, "#step-valores")

      view
      |> form("#land-form", land: %{asking_price: "310000.12"})
      |> put_submitter("#next-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/new?step=3")
      assert has_element?(view, "#land-total", "R$310,000.12")
      assert has_element?(view, "#step-documentos")

      view
      |> form("#land-form",
        land: %{checks: %{"0" => %{answer: "yes"}}}
      )
      |> put_submitter("#previous-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/new?step=2")
      assert has_element?(view, "#land_asking_price[value='R$310,000.12']")

      view
      |> form("#land-form")
      |> put_submitter("#navigate-3")
      |> render_submit()

      assert has_element?(view, "#check-subdivision_approval option[value=yes][selected]")

      view
      |> form("#land-form")
      |> put_submitter("#navigate-4")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/new?step=4")
      assert has_element?(view, "#save-land", "Salvar terreno")
    end

    test "ao salvar com valor inválido, permaneço na revisão e posso voltar para corrigir",
         %{conn: conn, project: project, user: user} do
      land_fixture(user, project)
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/edit?step=2")

      view
      |> form("#land-form", land: %{asking_price: "abc"})
      |> put_submitter("#next-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/edit?step=3")
      assert has_element?(view, "#analysis-pending")

      view
      |> form("#land-form")
      |> put_submitter("#next-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/edit?step=4")

      view
      |> form("#land-form")
      |> render_submit()

      assert has_element?(view, "#step-revisao")

      assert has_element?(
               view,
               "#flash-error",
               "Não foi possível salvar. Revise os campos das etapas."
             )

      view
      |> form("#land-form")
      |> put_submitter("#navigate-2")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/edit?step=2")
      assert has_element?(view, "#step-valores")
      assert has_element?(view, "#land_asking_price[value='abc']")

      view
      |> form("#land-form", land: %{asking_price: "300000.00"})
      |> render_submit(%{"land" => %{"checks" => %{"0" => %{"answer" => "invalid"}}}})

      assert has_element?(view, "#step-valores")

      view
      |> form("#land-form")
      |> put_submitter("#navigate-3")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/edit?step=3")
      assert has_element?(view, "#step-documentos p", "is invalid")
    end
  end

  describe "Salvar um novo terreno" do
    test "ao salvar dados válidos, vejo o terreno cadastrado e a confirmação", %{
      conn: conn,
      project: project
    } do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/new")

      result =
        view
        |> form("#land-form",
          land: %{
            area_m2: "300",
            slope_percent: "2",
            property_type: "condominium",
            solar_orientation: "east",
            network_available: "yes",
            individual_registration: "yes"
          }
        )
        |> render_submit()

      {:ok, show, _html} = follow_redirect(result, conn, ~p"/projects/#{project}/land")
      assert has_element?(show, "#flash-info", "Terreno e diagnóstico salvos.")
      assert has_element?(show, "#land-details dd", "Condomínio")
      assert has_element?(show, "#land-analysis dd", "R$0.00")
    end

    test "ao tentar salvar sem área, vejo o erro no campo", %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/new")

      view
      |> form("#land-form", land: %{area_m2: ""})
      |> render_submit()

      assert has_element?(view, "#land-form div:has(> input#land_area_m2) p", "can't be blank")
    end

    test "se outra aba já cadastrou o terreno, recebo uma mensagem de duplicidade",
         %{conn: conn, project: project, user: user} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/new")
      land_fixture(user, project)

      view
      |> form("#land-form",
        land: %{
          area_m2: "300",
          slope_percent: "2",
          property_type: "condominium",
          solar_orientation: "east",
          network_available: "yes",
          individual_registration: "yes"
        }
      )
      |> render_submit()

      assert has_element?(view, "#land-save-error", "este projeto já possui uma ficha de terreno")
    end
  end

  describe "Editar um terreno salvo" do
    setup %{user: user, project: project} do
      %{land: land_fixture(user, project)}
    end

    test "ao alterar o preço e uma resposta, vejo ambos atualizados após salvar",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/edit?step=2")

      view
      |> form("#land-form", land: %{asking_price: "290000"})
      |> put_submitter("#navigate-3")
      |> render_submit()

      result =
        view
        |> form("#land-form",
          land: %{
            checks: %{"0" => %{answer: "yes"}}
          }
        )
        |> render_submit()

      {:ok, show, _html} = follow_redirect(result, conn)
      assert has_element?(show, "#flash-info", "Terreno e diagnóstico salvos.")
      assert has_element?(show, "#land-details dd", "R$290,000.00")
      assert has_element?(show, "#check-closing_costs > p", "Sim")
      refute has_element?(show, "#land-checklist textarea")
    end

    test "ao informar preço negativo, vejo o erro sem perder o valor digitado",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/edit?step=2")

      view
      |> form("#land-form", land: %{asking_price: "-1"})
      |> render_submit()

      assert has_element?(view, "#land_asking_price[value='-R$1.00']")

      assert has_element?(
               view,
               "#land-form div:has(> input#land_asking_price) p",
               "must be greater than"
             )
    end
  end

  describe "Concluir o cadastro" do
    test "ao preencher as quatro etapas e salvar, vejo o diagnóstico salvo",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/new")
      checks = Map.new(0..5, &{to_string(&1), %{answer: "yes"}})

      view
      |> form("#land-form",
        land: %{
          area_m2: "300",
          slope_percent: "2",
          property_type: "condominium",
          solar_orientation: "east",
          network_available: "yes",
          individual_registration: "yes"
        }
      )
      |> put_submitter("#next-step")
      |> render_submit()

      view
      |> form("#land-form",
        land: %{
          asking_price: "300000",
          market_reference_price: "320000",
          infrastructure_estimate: "0"
        }
      )
      |> put_submitter("#next-step")
      |> render_submit()

      view
      |> form("#land-form", land: %{checks: checks})
      |> put_submitter("#next-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/new?step=4")
      assert has_element?(view, "#land-status", "Terreno seguro")
      assert has_element?(view, "#diagnosis-mode", "Em edição")
      refute has_element?(view, "#land-form input[name^='land[']")

      view
      |> form("#land-form")
      |> put_submitter("#previous-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/new?step=3")
      assert has_element?(view, "#land_checks_0_answer option[value=yes][selected]")

      view
      |> form("#land-form")
      |> put_submitter("#next-step")
      |> render_submit()

      assert_patch(view, ~p"/projects/#{project}/land/new?step=4")

      result = view |> form("#land-form") |> render_submit()
      {:ok, show, _html} = follow_redirect(result, conn)
      assert has_element?(show, "#land-status", "Terreno seguro")
      assert has_element?(show, "#diagnosis-mode", "Diagnóstico salvo")
      assert has_element?(show, "#flash-info", "Terreno e diagnóstico salvos.")
      assert has_element?(show, "#saved-land-information > summary", "Consultar informações")
    end
  end
end
