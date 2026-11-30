defmodule CasaEmDiaWeb.RegistrationDeliveryTest do
  use CasaEmDiaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import CasaEmDia.DataCase, only: [errors_on: 1]
  import CasaEmDia.AccountsFixtures

  alias CasaEmDia.Accounts
  alias CasaEmDia.Mailer

  defmodule UnavailableAdapter do
    use Swoosh.Adapter, required_config: []
    def deliver(_email, _config), do: {:error, :service_unavailable}
  end

  test "delivery failure preserves the account and allows password login", %{conn: conn} do
    previous = Application.fetch_env!(:casa_em_dia, Mailer)
    Application.put_env(:casa_em_dia, Mailer, adapter: UnavailableAdapter)
    on_exit(fn -> Application.put_env(:casa_em_dia, Mailer, previous) end)

    attrs = valid_user_attributes()
    {:ok, view, _html} = live(conn, ~p"/users/register")

    view |> form("#registration_form", user: attrs) |> render_submit()

    flash = assert_redirect(view, ~p"/users/log_in")
    assert flash["error"] =~ "Sua conta foi criada"
    user = Accounts.get_user_by_email_and_password(attrs.email, attrs.password)
    assert user
    assert is_nil(user.confirmed_at)
    assert {:error, changeset} = Accounts.register_user(attrs)
    assert "has already been taken" in errors_on(changeset).email

    conn = post(conn, ~p"/users/log_in", user: attrs)
    assert get_session(conn, :user_token)
    assert redirected_to(conn) == ~p"/"
  end

  test "notification uses the configured sender", %{conn: _conn} do
    import Swoosh.TestAssertions
    previous = Application.fetch_env!(:casa_em_dia, :email_sender)
    Application.put_env(:casa_em_dia, :email_sender, {"Casa em Dia", "verified@example.com"})
    on_exit(fn -> Application.put_env(:casa_em_dia, :email_sender, previous) end)
    user = user_fixture()

    assert {:ok, email} =
             Accounts.deliver_user_confirmation_instructions(user, fn token ->
               "https://example.com/users/confirm/#{token}"
             end)

    assert email.from == {"Casa em Dia", "verified@example.com"}
    assert_email_sent(email)
  end
end
