defmodule GestaoCarmelo.Repo do
  use Ecto.Repo,
    otp_app: :gestao_carmelo,
    adapter: Ecto.Adapters.Postgres
end
