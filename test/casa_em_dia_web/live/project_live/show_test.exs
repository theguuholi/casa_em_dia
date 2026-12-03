defmodule CasaEmDiaWeb.ProjectLive.ShowTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.ProgramsFixtures
  import CasaEmDia.LandsFixtures
  import CasaEmDia.DecisionsFixtures

  describe "Consultando o projeto" do
    test "given project details, when opening the page, then financing and standards are displayed",
         %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)

      for {standard, label, approved} <- [
            {:low, "Baixo", true},
            {:normal, "Normal", false},
            {:high, "Alto", true}
          ] do
        project =
          project_fixture(user, %{construction_standard: standard, financing_approved: approved})

        {:ok, view, _html} = live(conn, ~p"/projects/#{project}")
        assert has_element?(view, "section[aria-labelledby='project-title'] dl", label)

        assert has_element?(
                 view,
                 "section[aria-labelledby='project-title'] dl",
                 if(approved, do: "Sim", else: "Não")
               )

        assert has_element?(view, "section[aria-labelledby='project-title'] dl", "Nova Odessa")
        assert has_element?(view, "section[aria-labelledby='project-title'] dl", "São Paulo")
        assert has_element?(view, "#project-title", project.name)
        assert has_element?(view, "#edit-project[href='/projects/#{project.id}/edit']")
      end
    end
  end

  describe "Painel de planejamento" do
    setup %{conn: conn} do
      user = user_fixture()
      project = project_fixture(user, %{available_capital: "800000"})
      %{conn: log_in_user(conn, user), user: user, project: project}
    end

    test "dados iniciais mostram estimativa e pendências sem afirmar que foram preenchidos", %{
      conn: conn,
      project: project
    } do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}")
      assert has_element?(view, "#budget-total", "R$644,114.71")
      assert has_element?(view, "#budget-capital", "R$800,000.00")
      assert has_element?(view, "#project-built-area", "161,0 m²")
      assert has_element?(view, "#project-room-count", "15 ambientes")
      assert has_element?(view, "#project-initial-values", "valores iniciais")
      assert has_element?(view, "#project-land-area", "Não cadastrado")
      assert has_element?(view, "#project-recommendation", "Recomendação pendente")
      assert has_element?(view, "#project-cost-construction", "Aguardando dados")
      assert has_element?(view, "#project-waiting", "Aluguel não informado")
      refute has_element?(view, "#project-room-warning")
      refute has_element?(view, "dialog, [role=dialog], form")
    end

    test "dados salvos alimentam áreas, orçamento, comparação e revisão de nomes", %{
      conn: conn,
      user: user,
      project: project
    } do
      land_fixture(user, project)

      program_fixture(user, project, %{
        rooms: [%{name: "Sala", area: "20"}, %{name: "sala", area: "10"}]
      })

      decision_fixture(user, project, %{
        has_land: true,
        has_property: false,
        ready_price: "1800000",
        monthly_rent: "4300"
      })

      {:ok, view, _html} = live(conn, ~p"/projects/#{project}")
      assert has_element?(view, "#project-built-area", "34,5 m²")
      assert has_element?(view, "#project-room-count", "2 ambientes")
      assert has_element?(view, "#project-room-list", "20 m²")
      assert has_element?(view, "#project-room-warning", "sala")
      assert has_element?(view, "#project-land-area", "300")
      assert has_element?(view, "#project-recommendation", "Construir")
      assert has_element?(view, "#project-cost-purchase", "R$1,872,000.00")
      assert has_element?(view, "#project-cost-renovation", "Não se aplica")
      assert has_element?(view, "#project-waiting", "R$51,600.00")
      assert has_element?(view, "#project-land-ownership", "não é somado")

      total =
        view
        |> element("#budget-total")
        |> render()
        |> LazyHTML.from_fragment()
        |> LazyHTML.text()
        |> String.trim()

      view |> element("#project-budget", "Orçamento real") |> render_click()
      assert_redirect(view, ~p"/projects/#{project}/budget")
      {:ok, budget, _html} = live(conn, ~p"/projects/#{project}/budget")
      assert has_element?(budget, "#budget-total", total)
    end

    test "programa vazio mostra orientação e terreno não adquirido é identificado", %{
      conn: conn,
      user: user,
      project: project
    } do
      empty_program_fixture(user, project)
      decision_fixture(user, project, %{has_land: false})
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}")
      assert has_element?(view, "#project-rooms-empty", "Nenhum ambiente definido")
      assert has_element?(view, "#project-built-area", "0,0 m²")
      assert has_element?(view, "#project-land-ownership", "é somado")
    end

    test "atalhos abrem as páginas existentes sem modais", %{conn: conn, project: project} do
      for {id, path, selector} <- [
            {"project-land", ~p"/projects/#{project}/land", "#land-title"},
            {"project-view-land", ~p"/projects/#{project}/land", "#land-title"},
            {"project-rooms", ~p"/projects/#{project}/rooms", "#rooms-title"},
            {"project-adjust-rooms", ~p"/projects/#{project}/rooms", "#rooms-title"},
            {"project-decision", ~p"/projects/#{project}/decision", "#decision-title"},
            {"project-adjust-decision", ~p"/projects/#{project}/decision", "#decision-title"},
            {"project-budget", ~p"/projects/#{project}/budget", "#budget-title"},
            {"project-adjust-budget", ~p"/projects/#{project}/budget", "#budget-title"},
            {"edit-project", ~p"/projects/#{project}/edit", "#project-form"},
            {"project-adjust-data", ~p"/projects/#{project}/edit", "#project-form"},
            {"budget-edit-capital", ~p"/projects/#{project}/edit", "#project-form"}
          ] do
        {:ok, view, _html} = live(conn, ~p"/projects/#{project}")
        result = view |> element("#" <> id) |> render_click()
        assert_redirect(view, path)
        {:ok, destination, _html} = follow_redirect(result, conn, path)
        assert has_element?(destination, selector)
      end
    end

    test "ao ajustar ambientes e voltar, o painel reflete os valores salvos", %{
      conn: conn,
      user: user,
      project: project
    } do
      program_fixture(user, project, %{rooms: [%{name: "Sala", area: "20"}]})
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}")
      result = view |> element("#project-rooms", "Ambientes") |> render_click()
      {:ok, rooms, _html} = follow_redirect(result, conn, ~p"/projects/#{project}/rooms")

      rooms
      |> form("#program-form", program: %{rooms: %{"0" => %{area: "40"}}})
      |> render_change()

      result = rooms |> element("#back-project", project.name) |> render_click()
      {:ok, dashboard, _html} = follow_redirect(result, conn, ~p"/projects/#{project}")
      assert has_element?(dashboard, "#project-built-area", "46,0 m²")
    end
  end

  describe "Acesso ao projeto" do
    test "given foreign or missing projects, when opening details, then access is rejected", %{
      conn: conn
    } do
      project = project_fixture(user_fixture())
      conn = log_in_user(conn, user_fixture())

      for id <- [project.id, Ecto.UUID.generate(), "invalid"] do
        assert_raise Ecto.NoResultsError, fn -> live(conn, ~p"/projects/#{id}") end
      end
    end
  end
end
