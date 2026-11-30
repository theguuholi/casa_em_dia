defmodule CasaEmDia.Repo do
  use Ecto.Repo,
    otp_app: :casa_em_dia,
    adapter: Ecto.Adapters.Postgres
end
