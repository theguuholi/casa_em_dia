defmodule CasaEmDia.Planning.Dates do
  @moduledoc "Validates only the order of known endpoints, allowing missing dates and concurrent stages."
  import Ecto.Changeset
  @doc "Rejects an end earlier than its start when both dates are known."
  @spec validate(Ecto.Changeset.t(), atom(), atom()) :: Ecto.Changeset.t()
  def validate(changeset, first, last) do
    case {get_field(changeset, first), get_field(changeset, last)} do
      {%Date{} = start, %Date{} = finish} ->
        if Date.compare(finish, start) == :lt,
          do: add_error(changeset, last, "deve ser igual ou posterior ao início"),
          else: changeset

      _ ->
        changeset
    end
  end
end
