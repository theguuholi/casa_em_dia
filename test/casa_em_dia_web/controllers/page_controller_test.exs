defmodule CasaEmDiaWeb.PageControllerTest do
  use CasaEmDiaWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    html = html_response(conn, 200)
    assert html =~ "Sua obra tem etapas."
    document = LazyHTML.from_document(html)
    assert document |> LazyHTML.query("main") |> Enum.count() == 1
    assert document |> LazyHTML.query("h1") |> Enum.count() == 1

    assert document |> LazyHTML.query("#home-register[href='/users/register']") |> Enum.count() ==
             1

    assert document |> LazyHTML.query("#como-funciona") |> Enum.count() == 1
    [policy] = get_resp_header(conn, "content-security-policy")
    assert policy =~ "script-src 'self'"
    assert policy =~ "object-src 'none'"
    assert policy =~ "frame-ancestors 'self'"
  end
end
