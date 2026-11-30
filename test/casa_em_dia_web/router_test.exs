defmodule CasaEmDiaWeb.RouterTest do
  use CasaEmDiaWeb.ConnCase, async: true

  test "API pipeline accepts JSON", %{conn: conn} do
    conn = conn |> put_req_header("accept", "application/json") |> CasaEmDiaWeb.Router.api([])
    assert conn.private.phoenix_format == "json"
  end

  test "API pipeline rejects incompatible content", %{conn: conn} do
    error =
      assert_raise Plug.Conn.WrapperError, fn ->
        conn |> put_req_header("accept", "text/html") |> CasaEmDiaWeb.Router.api([])
      end

    assert %Phoenix.NotAcceptableError{plug_status: 406} = error.reason
  end

  describe "authenticated browser access" do
    setup :register_and_log_in_user

    test "setup helper establishes a usable session", %{conn: conn, user: user} do
      conn = get(conn, ~p"/users/settings")
      assert html_response(conn, 200) =~ user.email
      assert conn.assigns.current_scope.user.id == user.id
    end
  end
end
