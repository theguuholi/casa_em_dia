defmodule CasaEmDia.Accounts.Scope do
  @moduledoc """
  Trusted access context for a request or LiveView session.

  Built from the authenticated user, never from submitted resource parameters.
  Contexts use this scope to enforce ownership at the query boundary.
  """
  alias CasaEmDia.Accounts.User

  defstruct user: nil

  @typedoc "Authenticated account carried by the scope, or nil in an empty struct."
  @type user :: User.t() | nil

  @typedoc "Access context passed to user-owned resource operations."
  @type t :: %__MODULE__{user: user()}

  @doc "Builds an access scope for a user; anonymous sessions have no scope."
  @spec for_user(User.t() | nil) :: t() | nil
  def for_user(%User{} = user), do: %__MODULE__{user: user}
  def for_user(nil), do: nil
end
