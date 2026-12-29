defmodule GestaoCarmelo.Tenants do
  @moduledoc """
  Contexto de gestão de clientes (fraternidades / tenants) do SaaS.
  """
  import Ecto.Query, warn: false
  alias GestaoCarmelo.Repo
  alias GestaoCarmelo.Tenants.Tenant

  def list_tenants do
    Tenant
    |> order_by([t], asc: t.display_name)
    |> Repo.all()
  end

  def get_tenant!(id), do: Repo.get!(Tenant, id)

  def get_tenant_by_slug(slug) when is_binary(slug) do
    Repo.get_by(Tenant, slug: String.downcase(slug))
  end

  def create_tenant(attrs \\ %{}) do
    %Tenant{}
    |> Tenant.changeset(attrs)
    |> Repo.insert()
  end

  def update_tenant(%Tenant{} = tenant, attrs) do
    tenant
    |> Tenant.changeset(attrs)
    |> Repo.update()
  end

  def toggle_active(%Tenant{} = tenant) do
    update_tenant(tenant, %{active: !tenant.active})
  end

  def toggle_module(%Tenant{} = tenant, module_name) do
    key = to_string(module_name)
    current_modules = tenant.enabled_modules || %{}
    updated_modules = Map.put(current_modules, key, !Map.get(current_modules, key, false))

    update_tenant(tenant, %{enabled_modules: updated_modules})
  end

  def change_tenant(%Tenant{} = tenant, attrs \\ %{}) do
    Tenant.changeset(tenant, attrs)
  end

  alias GestaoCarmelo.Accounts.Scope
  alias GestaoCarmelo.Tenants.Tenant

  @doc """
  Retorna um changeset para edição das configurações da fraternidade no escopo atual.
  """
  def change_tenant_settings(%Tenant{} = tenant, attrs \\ %{}) do
    Tenant.settings_changeset(tenant, attrs)
  end

  @doc """
  Atualiza os dados públicos da fraternidade respeitando o Scope multi-tenant.
  """
  def update_tenant_settings(%Scope{} = scope, %Tenant{} = tenant, attrs) do
    cond do
      Scope.super_admin?(scope) ||
          (Scope.diretoria?(scope) && scope.tenant && scope.tenant.id == tenant.id) ->
        tenant
        |> Tenant.settings_changeset(attrs)
        |> Repo.update()

      true ->
        {:error, :unauthorized}
    end
  end
end
