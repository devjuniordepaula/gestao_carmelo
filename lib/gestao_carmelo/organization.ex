defmodule GestaoCarmelo.Organization do
  @moduledoc """
  Contexto do organograma da fraternidade (isolado por tenant).
  Membros têm acesso de leitura; Diretoria e Super Admin gerenciam os cargos.
  """

  import Ecto.Query, warn: false

  alias GestaoCarmelo.Repo
  alias GestaoCarmelo.Accounts.{Scope, User}
  alias GestaoCarmelo.Organization.Position

  def list_positions(%Scope{} = scope) do
    with {:ok, query} <- read_query(scope) do
      query
      |> preload([:user])
      |> order_by([p], asc: p.level, asc: p.area, asc: p.title)
      |> Repo.all()
    else
      _ -> []
    end
  end

  def change_position(%Position{} = position, attrs \\ %{}) do
    Position.changeset(position, attrs)
  end

  def create_position(%Scope{} = scope, attrs) do
    cond do
      authorize_write?(scope) && scope.tenant ->
        user_id = Map.get(attrs, "user_id") || Map.get(attrs, :user_id)

        if valid_optional_user?(user_id, scope.tenant.id) do
          %Position{tenant_id: scope.tenant.id}
          |> Position.changeset(attrs)
          |> Repo.insert()
        else
          {:error, :invalid_user}
        end

      true ->
        {:error, :unauthorized}
    end
  end

  def delete_position(%Scope{} = scope, id) do
    with {:ok, query} <- read_query(scope),
         true <- authorize_write?(scope),
         %Position{} = position <- Repo.get(query, id) do
      Repo.delete(position)
    else
      nil -> {:error, :not_found}
      _ -> {:error, :unauthorized}
    end
  end

  defp read_query(%Scope{} = scope) do
    cond do
      Scope.super_admin?(scope) && is_nil(scope.tenant) ->
        {:ok, from(p in Position)}

      scope.tenant && scope.user ->
        {:ok, from(p in Position, where: p.tenant_id == ^scope.tenant.id)}

      true ->
        {:error, :unauthorized}
    end
  end

  defp authorize_write?(%Scope{} = scope) do
    Scope.super_admin?(scope) || Scope.diretoria?(scope)
  end

  defp valid_optional_user?(nil, _tenant_id), do: true
  defp valid_optional_user?("", _tenant_id), do: true

  defp valid_optional_user?(user_id, tenant_id) do
    case Repo.get(User, user_id) do
      %User{tenant_id: ^tenant_id} -> true
      _ -> false
    end
  end
end
