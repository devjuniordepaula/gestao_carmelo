defmodule GestaoCarmelo.Studies do
  @moduledoc """
  Contexto de estudos e materiais formativos (isolado por tenant).
  Membros têm acesso de leitura; Diretoria e Super Admin gerenciam os conteúdos.
  """

  import Ecto.Query, warn: false

  alias GestaoCarmelo.Repo
  alias GestaoCarmelo.Accounts.Scope
  alias GestaoCarmelo.Studies.Material

  def list_materials(%Scope{} = scope, opts \\ []) do
    category = Keyword.get(opts, :category)

    with {:ok, query} <- read_query(scope) do
      query
      |> maybe_filter_category(category)
      |> preload([:created_by])
      |> order_by([m], desc: m.published_on, desc: m.id)
      |> Repo.all()
    else
      _ -> []
    end
  end

  def list_categories(%Scope{} = scope) do
    with {:ok, query} <- read_query(scope) do
      query
      |> select([m], m.category)
      |> distinct(true)
      |> order_by([m], asc: m.category)
      |> Repo.all()
    else
      _ -> []
    end
  end

  def change_material(%Material{} = material, attrs \\ %{}) do
    Material.changeset(material, attrs)
  end

  def create_material(%Scope{} = scope, attrs) do
    cond do
      authorize_write?(scope) && scope.tenant ->
        %Material{tenant_id: scope.tenant.id, created_by_id: scope.user && scope.user.id}
        |> Material.changeset(attrs)
        |> Repo.insert()

      true ->
        {:error, :unauthorized}
    end
  end

  def delete_material(%Scope{} = scope, id) do
    with {:ok, query} <- read_query(scope),
         true <- authorize_write?(scope),
         %Material{} = material <- Repo.get(query, id) do
      Repo.delete(material)
    else
      nil -> {:error, :not_found}
      _ -> {:error, :unauthorized}
    end
  end

  defp read_query(%Scope{} = scope) do
    cond do
      Scope.super_admin?(scope) && is_nil(scope.tenant) ->
        {:ok, from(m in Material)}

      scope.tenant && scope.user ->
        {:ok, from(m in Material, where: m.tenant_id == ^scope.tenant.id)}

      true ->
        {:error, :unauthorized}
    end
  end

  defp authorize_write?(%Scope{} = scope) do
    Scope.super_admin?(scope) || Scope.diretoria?(scope)
  end

  defp maybe_filter_category(query, category) when category in [nil, "", "all"], do: query
  defp maybe_filter_category(query, category), do: where(query, [m], m.category == ^category)
end
