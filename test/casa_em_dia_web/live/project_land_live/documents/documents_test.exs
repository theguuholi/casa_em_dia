defmodule CasaEmDiaWeb.ProjectLandLive.DocumentsTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  describe "Verificações documentais" do
    setup :register_and_log_in_user

    setup %{user: user} do
      project = project_fixture(user)
      land_fixture(user, project)
      %{project: project}
    end

    test "ao responder Não, vejo a resposta selecionada e uma pendência",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/edit?step=3")

      view
      |> form("#land-form", land: %{checks: %{"0" => %{answer: "no"}}})
      |> render_change()

      assert has_element?(
               view,
               "#step-documentos #land_checks_0_answer option[value=no][selected]"
             )

      assert has_element?(view, "#land-documents", "1")
    end

    test "ao corrigir Não para Sim, a contagem de pendências volta a zero",
         %{conn: conn, project: project} do
      {:ok, view, _html} = live(conn, ~p"/projects/#{project}/land/edit?step=3")

      view
      |> form("#land-form", land: %{checks: %{"0" => %{answer: "no"}}})
      |> render_change()

      view
      |> form("#land-form", land: %{checks: %{"0" => %{answer: "yes"}}})
      |> render_change()

      assert has_element?(
               view,
               "#step-documentos #land_checks_0_answer option[value=yes][selected]"
             )

      assert has_element?(view, "#land-documents", "0")

      refute has_element?(
               view,
               "#step-documentos #land_checks_0_answer option[value=no][selected]"
             )
    end
  end
end
