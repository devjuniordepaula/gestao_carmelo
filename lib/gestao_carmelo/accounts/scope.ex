defmodule GestaoCarmelo.Accounts.Scope do
  alias GestaoCarmelo.Accounts.User
  alias GestaoCarmelo.Tenants.Tenant
  alias GestaoCarmelo.Repo

  defstruct user: nil, tenant: nil

  def for_user(%User{} = user) do
    user = Repo.preload(user, :tenant)
    %__MODULE__{user: user, tenant: user.tenant}
  end

  def for_user(nil), do: nil

  def super_admin?(%__MODULE__{user: %User{role: :super_admin}}), do: true
  def super_admin?(_), do: false

  def diretoria?(%__MODULE__{user: %User{role: role}}) when role in [:super_admin, :diretoria],
    do: true

  def diretoria?(_), do: false

  def active_tenant?(%__MODULE__{user: %User{role: :super_admin}}), do: true
  def active_tenant?(%__MODULE__{tenant: %Tenant{active: true}}), do: true
  def active_tenant?(_), do: false

  def module_enabled?(%__MODULE__{user: %User{role: :super_admin}}, _mod), do: true

  def module_enabled?(%__MODULE__{tenant: %Tenant{enabled_modules: modules}}, mod)
      when is_map(modules) do
    Map.get(modules, to_string(mod), false) == true
  end

  def module_enabled?(_, _), do: false
end
