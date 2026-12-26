defmodule GestaoCarmelo.Workers.InviteEmailWorker do
  @moduledoc """
  Worker assíncrono para disparo do e-mail de convite.
  Mantido fino: apenas busca o usuário e delega ao UserNotifier.
  """
  use Oban.Worker, queue: :mailers, max_attempts: 3

  alias GestaoCarmelo.Accounts
  alias GestaoCarmelo.Accounts.UserNotifier

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"user_id" => user_id, "invite_url" => invite_url}}) do
    case Accounts.get_user_by_id(user_id) do
      nil ->
        :ok

      user ->
        case UserNotifier.deliver_invite_instructions(user, invite_url) do
          {:ok, _metadata} -> :ok
          {:error, reason} -> {:error, reason}
        end
    end
  end
end
