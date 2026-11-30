defmodule CasaEmDiaWeb.UserRegistrationLiveTest do
  use CasaEmDiaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import CasaEmDia.AccountsFixtures

  describe "Registration page" do
    test "renders registration page", %{conn: conn} do
      {:ok, lv, html} = live(conn, ~p"/users/register")

      assert has_element?(
               lv,
               "#registration_form[phx-submit='save'][phx-change='validate'][method='post']"
             )

      assert has_element?(lv, "#registration_form input[name='user[email]'][type='email']")
      assert has_element?(lv, "#registration_form input[name='user[password]'][type='password']")
      assert html =~ "Criar sua conta"
      assert html =~ "Entrar"
    end

    test "redirects if already logged in", %{conn: conn} do
      result =
        conn
        |> log_in_user(user_fixture())
        |> live(~p"/users/register")
        |> follow_redirect(conn, "/")

      assert {:ok, _conn} = result
    end

    test "renders errors for invalid data", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      result =
        lv
        |> element("#registration_form")
        |> render_change(user: %{"email" => "with spaces", "password" => "too short"})

      assert result =~ "Criar sua conta"
      assert result =~ "must have the @ sign and no spaces"
      assert result =~ "should be at least 12 character"
    end
  end

  describe "register user" do
    test "given a rejected submission, when corrected, then validation clears the error", %{
      conn: conn
    } do
      {:ok, view, _html} = live(conn, ~p"/users/register")

      view
      |> form("#registration_form", user: %{email: "invalid", password: "short"})
      |> render_submit()

      assert has_element?(view, "#registration_form", "Confira os campos abaixo para continuar.")

      view |> form("#registration_form", user: valid_user_attributes()) |> render_change()
      refute has_element?(view, "#registration_form", "Confira os campos abaixo para continuar.")
      refute has_element?(view, "#registration_form", "must have the @ sign")
    end

    test "creates account and logs the user in", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      email = unique_user_email()
      form = form(lv, "#registration_form", user: valid_user_attributes(email: email))
      render_submit(form)
      conn = follow_trigger_action(form, conn)

      assert redirected_to(conn) == ~p"/"

      # Now do a logged in request and assert on the menu
      conn = get(conn, "/")
      response = html_response(conn, 200)
      assert response =~ email
      assert response =~ "Minha conta"
      assert response =~ "Sair"
    end

    test "renders errors for duplicated email", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      user = user_fixture(%{email: "test@email.com"})

      result =
        lv
        |> form("#registration_form",
          user: %{"email" => user.email, "password" => "valid_password"}
        )
        |> render_submit()

      assert result =~ "has already been taken"
    end
  end

  describe "registration navigation" do
    test "redirects to login page when the Log in button is clicked", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      {:ok, _login_live, login_html} =
        lv
        |> element("#registration-login")
        |> render_click()
        |> follow_redirect(conn, ~p"/users/log_in")

      assert login_html =~ "Entrar na sua conta"
    end
  end
end
