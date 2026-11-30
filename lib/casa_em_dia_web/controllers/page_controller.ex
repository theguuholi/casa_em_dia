defmodule CasaEmDiaWeb.PageController do
  use CasaEmDiaWeb, :controller

  def home(conn, _params) do
    # The home page is often custom made,
    # so skip the default app layout.
    render(conn, :home, layout: false, page_title: "Sua obra, sua casa")
  end
end
