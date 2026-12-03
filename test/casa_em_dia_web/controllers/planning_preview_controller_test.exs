defmodule CasaEmDiaWeb.PlanningPreviewControllerTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import CasaEmDia.AccountsFixtures

  describe "Acesso à prévia estática" do
    test "exige login em todas as páginas", %{conn: conn} do
      for path <- [
            ~p"/planning-preview",
            ~p"/planning-preview/stage",
            ~p"/planning-preview/expenses/new",
            ~p"/planning-preview/expenses/example/edit"
          ] do
        assert conn |> get(path) |> redirected_to() == ~p"/users/log_in"
      end
    end

    test "usuário sem projetos consegue consultar todos os exemplos", %{conn: conn} do
      conn = log_in_user(conn, user_fixture())

      for {path, selector} <- [
            {~p"/planning-preview", "#preview-stage-link"},
            {~p"/planning-preview/stage", "#stage-actual"},
            {~p"/planning-preview/stage?state=empty", "#expenses-empty"},
            {~p"/planning-preview/stage?state=over-budget", "#stage-over-budget"},
            {~p"/planning-preview/expenses/new", "#expense-save[disabled]"},
            {~p"/planning-preview/expenses/example/edit", "#expense-save[disabled]"}
          ] do
        document = conn |> get(path) |> html_response(200) |> LazyHTML.from_document()
        assert document |> LazyHTML.query(selector) |> Enum.count() == 1
        assert document |> LazyHTML.query("#preview-notice") |> Enum.count() == 1
        assert document |> LazyHTML.query("h1") |> Enum.count() == 1
      end
    end

    test "não oferece endpoint de escrita para os gastos", %{conn: conn} do
      conn = log_in_user(conn, user_fixture())

      response = post(conn, "/planning-preview/expenses", %{"amount" => "100"})
      assert response.status == 404
    end
  end
end
