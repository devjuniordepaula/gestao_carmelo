defmodule GestaoCarmelo.Store do
  @moduledoc """
  Contexto da Lojinha (isolado por tenant e protegido pela feature flag :store).
  """

  import Ecto.Query, warn: false

  alias GestaoCarmelo.Repo
  alias GestaoCarmelo.Accounts.Scope
  alias GestaoCarmelo.Store.Product
  alias GestaoCarmelo.Tenants.Tenant

  def list_products(%Scope{} = scope) do
    with {:ok, query} <- scoped_query(scope) do
      query
      |> order_by([p], desc: p.active, asc: p.name)
      |> Repo.all()
    else
      _ -> []
    end
  end

  def list_public_catalog_by_slug(slug) when is_binary(slug) do
    case Repo.get_by(Tenant, slug: slug, active: true) do
      %Tenant{} = tenant ->
        if Map.get(tenant.enabled_modules || %{}, "store") do
          products =
            from(p in Product,
              where: p.tenant_id == ^tenant.id and p.active == true,
              order_by: [asc: p.category, asc: p.name]
            )
            |> Repo.all()

          {:ok, tenant, products}
        else
          {:error, :store_disabled}
        end

      nil ->
        {:error, :not_found}
    end
  end

  def change_product(%Product{} = product, attrs \\ %{}) do
    Product.changeset(product, attrs)
  end

  def create_product(%Scope{} = scope, attrs) do
    if authorize_manage?(scope) && scope.tenant do
      %Product{tenant_id: scope.tenant.id}
      |> Product.changeset(attrs)
      |> Repo.insert()
    else
      {:error, :unauthorized}
    end
  end

  def toggle_product_active(%Scope{} = scope, id) do
    with {:ok, query} <- scoped_query(scope),
         %Product{} = product <- Repo.get(query, id) do
      product
      |> Product.changeset(%{active: !product.active})
      |> Repo.update()
    else
      nil -> {:error, :not_found}
      _ -> {:error, :unauthorized}
    end
  end

  def delete_product(%Scope{} = scope, id) do
    with {:ok, query} <- scoped_query(scope),
         %Product{} = product <- Repo.get(query, id) do
      Repo.delete(product)
    else
      nil -> {:error, :not_found}
      _ -> {:error, :unauthorized}
    end
  end

  defp scoped_query(%Scope{} = scope) do
    cond do
      Scope.super_admin?(scope) && is_nil(scope.tenant) ->
        {:ok, from(p in Product)}

      authorize_manage?(scope) && scope.tenant ->
        {:ok, from(p in Product, where: p.tenant_id == ^scope.tenant.id)}

      true ->
        {:error, :unauthorized}
    end
  end

  defp authorize_manage?(%Scope{} = scope) do
    (Scope.super_admin?(scope) || Scope.diretoria?(scope)) &&
      Scope.module_enabled?(scope, :store)
  end
end
