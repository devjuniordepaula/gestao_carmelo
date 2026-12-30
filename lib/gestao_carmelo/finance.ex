defmodule GestaoCarmelo.Finance do
  @moduledoc """
  Contexto de gestão financeira isolado por fraternidade (multi-tenant).
  """

  import Ecto.Query, warn: false

  alias GestaoCarmelo.Repo
  alias GestaoCarmelo.Accounts.Scope
  alias GestaoCarmelo.Finance.Transaction

  @doc """
  Lista lançamentos do escopo atual, ordenados pela data mais recente.
  Aceita filtro opcional por `type` (:income | :expense) e `status`.
  """
  def list_transactions(%Scope{} = scope, opts \\ []) do
    with {:ok, query} <- scoped_query(scope) do
      query
      |> maybe_filter_type(Keyword.get(opts, :type))
      |> maybe_filter_status(Keyword.get(opts, :status))
      |> order_by([t], desc: t.occurred_on, desc: t.id)
      |> Repo.all()
    else
      _ -> []
    end
  end

  @doc """
  Calcula totais (entradas, saídas e saldo) em centavos para lançamentos pagos.
  """
  def summarize(%Scope{} = scope) do
    with {:ok, query} <- scoped_query(scope) do
      rows =
        query
        |> where([t], t.status == :paid)
        |> group_by([t], t.type)
        |> select([t], {t.type, sum(t.amount_cents)})
        |> Repo.all()
        |> Map.new()

      income = Map.get(rows, :income, 0) || 0
      expense = Map.get(rows, :expense, 0) || 0

      %{income_cents: income, expense_cents: expense, balance_cents: income - expense}
    else
      _ -> %{income_cents: 0, expense_cents: 0, balance_cents: 0}
    end
  end

  def change_transaction(%Transaction{} = transaction, attrs \\ %{}) do
    Transaction.changeset(transaction, attrs)
  end

  def create_transaction(%Scope{} = scope, attrs) do
    cond do
      authorize_write?(scope) && scope.tenant ->
        %Transaction{tenant_id: scope.tenant.id, created_by_id: scope.user.id}
        |> Transaction.changeset(attrs)
        |> Repo.insert()

      true ->
        {:error, :unauthorized}
    end
  end

  def delete_transaction(%Scope{} = scope, id) do
    with {:ok, query} <- scoped_query(scope),
         true <- authorize_write?(scope),
         %Transaction{} = transaction <- Repo.get(query, id) do
      Repo.delete(transaction)
    else
      nil -> {:error, :not_found}
      _ -> {:error, :unauthorized}
    end
  end

  defp scoped_query(%Scope{} = scope) do
    cond do
      Scope.super_admin?(scope) && is_nil(scope.tenant) ->
        {:ok, from(t in Transaction)}

      (Scope.super_admin?(scope) || Scope.diretoria?(scope)) && scope.tenant ->
        {:ok, from(t in Transaction, where: t.tenant_id == ^scope.tenant.id)}

      true ->
        {:error, :unauthorized}
    end
  end

  defp authorize_write?(%Scope{} = scope) do
    Scope.super_admin?(scope) || Scope.diretoria?(scope)
  end

  defp maybe_filter_type(query, type) when type in [:income, :expense],
    do: where(query, [t], t.type == ^type)

  defp maybe_filter_type(query, _), do: query

  defp maybe_filter_status(query, status) when status in [:pending, :paid, :cancelled],
    do: where(query, [t], t.status == ^status)

  defp maybe_filter_status(query, _), do: query
end
