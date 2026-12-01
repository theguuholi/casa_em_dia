defmodule CasaEmDiaWeb.ProjectLandLive.DocumentsTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  import CasaEmDia.ProjectsFixtures
  import CasaEmDia.LandsFixtures

  describe "render/1 — documentary answers" do
    setup :register_and_log_in_user

    setup %{user: user} do
      project = project_fixture(user)
      land_fixture(user, project)
      %{project: project}
    end

    test "given the documents step, when answering No, then the selected answer and count update",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/edit?etapa=documentos")

      view |> form("#land-form", land: %{checks: %{"0" => %{answer: "no"}}}) |> render_change()

      assert has_element?(
               view,
               "#step-documentos:not([hidden]) #land_checks_0_answer option[value=no][selected]"
             )

      assert has_element?(view, "#land-documents", "1")
    end

    test "given a negative answer, when correcting it to Yes, then the count returns to zero",
         ctx do
      {:ok, view, _html} = live(ctx.conn, ~p"/projects/#{ctx.project}/land/edit?etapa=documentos")
      view |> form("#land-form", land: %{checks: %{"0" => %{answer: "no"}}}) |> render_change()

      view |> form("#land-form", land: %{checks: %{"0" => %{answer: "yes"}}}) |> render_change()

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
