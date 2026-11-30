defmodule CasaEmDiaWeb.UserLoginLive do
  use CasaEmDiaWeb, :live_view

  def mount(_params, _session, socket) do
    email = Phoenix.Flash.get(socket.assigns.flash, :email)
    form = to_form(%{"email" => email}, as: "user")
    {:ok, assign(socket, form: form, page_title: "Entrar"), temporary_assigns: [form: form]}
  end
end
