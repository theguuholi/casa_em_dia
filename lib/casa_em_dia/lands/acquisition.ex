defmodule CasaEmDia.Lands.Acquisition do
  @moduledoc "Calculates remaining land acquisition cost without changing the recorded asking or market price. Unknown acquisition keeps the legacy ownership answer as a fallback."
  alias CasaEmDia.Lands.ProjectLand

  @doc "Returns the remaining cost, or nil when purchase information is incomplete. Explicit acquisition status takes precedence over legacy ownership."
  @spec balance(ProjectLand.t() | nil, boolean() | nil) :: Money.t() | nil
  def balance(%ProjectLand{acquisition_status: :paid}, _), do: Money.new(0)

  def balance(%ProjectLand{acquisition_status: :paying, outstanding_balance: balance}, _),
    do: balance

  def balance(%ProjectLand{acquisition_status: :to_buy, asking_price: price}, _), do: price
  def balance(_, true), do: Money.new(0)
  def balance(%ProjectLand{asking_price: price}, false), do: price
  def balance(_, _), do: nil
end
