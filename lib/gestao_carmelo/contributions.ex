defmodule GestaoCarmelo.Contributions do
  @moduledoc """
  Contexto de mensalidades/contribuições dos membros isolado por fraternidade.
  """

  import Ecto.Query, warn: false

  alias GestaoCarmelo.Repo
  alias GestaoCarmelo.Accounts.{Scope, User}
  alias GestaoCarmelo.Contributions.Contribution
  alias GestaoCarmelo.Finance.Transaction

  def list_contributions(%Scope{} = scope, opts \\ []) do
    with {:ok, query} <- scoped_query(scope) do
      query
      |> maybe_filter_status(Keyword.get(opts, :status))
      |> preload([:user])
      |> order_by([c], desc: c.reference_month, asc: c.due_date, desc: c.id)
      |> Repo.all()
    else
      _ -> []
    end
  end

  def summarize(%Scope{} = scope) do
    with {:ok, query} <- scoped_query(scope) do
      rows =
        query
        |> group_by([c], c.status)
        |> select([c], {c.status, sum(c.amount_cents)})
        |> Repo.all()
        |> Map.new()

      %{
        pending_cents: Map.get(rows, :pending, 0) || 0,
        paid_cents: Map.get(rows, :paid, 0) || 0,
        waived_cents: Map.get(rows, :waived, 0) || 0
      }
    else
      _ -> %{pending_cents: 0, paid_cents: 0, waived_cents: 0}
    end
  end

  def change_contribution(%Contribution{} = contribution, attrs \\ %{}) do
    Contribution.changeset(contribution, attrs)
  end

  def create_contribution(%Scope{} = scope, attrs) do
    cond do
      authorize_write?(scope) && scope.tenant ->
        user_id = Map.get(attrs, "user_id") || Map.get(attrs, :user_id)

        with %User{tenant_id: tenant_id} when tenant_id == scope.tenant.id <-
               get_user(user_id) do
          %Contribution{tenant_id: scope.tenant.id}
          |> Contribution.changeset(attrs)
          |> Repo.insert()
        else
          _ -> {:error, :invalid_user}
        end

      true ->
        {:error, :unauthorized}
    end
  end

  @doc """
  Marca uma contribuição como paga e registra a entrada correspondente no Financeiro
  na mesma transação (`Ecto.Multi`).
  """
  def mark_as_paid(%Scope{} = scope, id) do
    with {:ok, query} <- scoped_query(scope),
         true <- authorize_write?(scope),
         %Contribution{} = contribution <- query |> preload(:user) |> Repo.get(id),
         true <- contribution.status == :pending do
      member_name = contribution.user.full_name || contribution.user.email
      ref_label = Calendar.strftime(contribution.reference_month, "%m/%Y")

      Ecto.Multi.new()
      |> Ecto.Multi.insert(
        :transaction,
        Transaction.changeset(
          %Transaction{tenant_id: contribution.tenant_id, created_by_id: scope.user.id},
          %{
            type: :income,
            category: "Contribuição",
            description: "Contribuição #{ref_label} - #{member_name}",
            amount_cents: contribution.amount_cents,
            occurred_on: Date.utc_today(),
            status: :paid
          }
        )
      )
      |> Ecto.Multi.update(:contribution, fn %{transaction: tx} ->
        Ecto.Changeset.change(contribution,
          status: :paid,
          paid_at: DateTime.utc_now(:second),
          transaction_id: tx.id
        )
      end)
      |> Repo.transaction()
      |> case do
        {:ok, %{contribution: updated}} -> {:ok, updated}
        {:error, _step, reason, _} -> {:error, reason}
      end
    else
      nil -> {:error, :not_found}
      false -> {:error, :already_settled}
      _ -> {:error, :unauthorized}
    end
  end

  def delete_contribution(%Scope{} = scope, id) do
    with {:ok, query} <- scoped_query(scope),
         true <- authorize_write?(scope),
         %Contribution{} = contribution <- Repo.get(query, id) do
      Repo.delete(contribution)
    else
      nil -> {:error, :not_found}
      _ -> {:error, :unauthorized}
    end
  end

  defp get_user(nil), do: nil
  defp get_user(""), do: nil
  defp get_user(id), do: Repo.get(User, id)

  defp scoped_query(%Scope{} = scope) do
    cond do
      Scope.super_admin?(scope) && is_nil(scope.tenant) ->
        {:ok, from(c in Contribution)}

      (Scope.super_admin?(scope) || Scope.diretoria?(scope)) && scope.tenant ->
        {:ok, from(c in Contribution, where: c.tenant_id == ^scope.tenant.id)}

      true ->
        {:error, :unauthorized}
    end
  end

  defp authorize_write?(%Scope{} = scope) do
    Scope.super_admin?(scope) || Scope.diretoria?(scope)
  end

  defp maybe_filter_status(query, status) when status in [:pending, :paid, :waived],
    do: where(query, [c], c.status == ^status)

  defp maybe_filter_status(query, _), do: query
end
