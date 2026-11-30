defmodule CasaEmDia.PasswordPolicyTest do
  use CasaEmDia.DataCase, async: true

  alias CasaEmDia.Accounts.User

  test "registration and password changes require each character category" do
    cases = [
      {"lowercaseonly1", "at least one upper case character"},
      {"UPPERCASEONLY1", "at least one lower case character"},
      {"OnlyLettersHere", "at least one digit or punctuation character"}
    ]

    for {password, error} <- cases do
      registration =
        User.registration_changeset(%User{}, %{email: "owner@example.com", password: password},
          hash_password: false,
          validate_email: false
        )

      change = User.password_changeset(%User{}, %{password: password}, hash_password: false)
      assert error in errors_on(registration).password
      assert error in errors_on(change).password
    end
  end

  test "accepts twelve characters with a number or a supported symbol" do
    for password <- ["Abcdefghijk1", "Abcdefghijk!"] do
      assert User.password_changeset(%User{}, %{password: password}, hash_password: false).valid?
    end
  end

  test "new rules do not invalidate authentication of existing passwords" do
    user = %User{hashed_password: Bcrypt.hash_pwd_salt("legacy password")}
    assert User.valid_password?(user, "legacy password")
  end
end
