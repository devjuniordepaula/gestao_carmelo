defmodule GestaoCarmelo.Audit do
  @moduledoc """
  Contexto de auditoria (somente leitura pela Diretoria e gravação interna via Scope).
  """

  import Ecto.Query, warn: false

  alias GestaoCarmelo.Repo
  alias GestaoCarmelo.Accounts.Scope
  alias GestaoCarmelo.Audit.Log

  @doc """
  Lista os registros de auditoria mais recentes no escopo atual.
  """
  def list_logs(%Scope{} = scope, opts \\ []) do
    limit = Keyword.get(opts, :limit, 100)
    resource = Keyword.get(opts, :resource)

    with {:ok, query} <- scoped_query(scope) do
      query
      |> maybe_filter_resource(resource)
      |> preload([:actor])
      |> order_by([l], desc: l.inserted_at, desc: l.id)
      |> limit(^limit)
      |> Repo.all()
    else
      _ -> []
    end
  end

  @doc """
  Registra uma ação de auditoria vinculada ao tenant e ao usuário do escopo atual.
  """
  def record(%Scope{} = scope, action, resource, resource_id \\ nil, metadata \\ %{}) do
    if scope.tenant do
      %Log{
        tenant_id: scope.tenant.id,
        actor_id: scope.user && scope.user.id
      }
      |> Log.changeset(%{
        action: to_string(action),
        resource: to_string(resource),
        resource_id: if(is_nil(resource_id), do: nil, else: to_string(resource_id)),
        metadata: metadata
      })
      |> Repo.insert()
    else
      {:error, :missing_tenant}
    end
  end

  defp scoped_query(%Scope{} = scope) do
    cond do
      Scope.super_admin?(scope) && is_nil(scope.tenant) ->
        {:ok, from(l in Log)}

      (Scope.super_admin?(scope) || Scope.diretoria?(scope)) && scope.tenant ->
        {:ok, from(l in Log, where: l.tenant_id == ^scope.tenant.id)}

      true ->
        {:error, :unauthorized}
    end
  end

  defp maybe_filter_resource(query, resource) when resource in [nil, "", "all"], do: query
  defp maybe_filter_resource(query, resource), do: where(query, [l], l.resource == ^resource)
end
