defmodule GestaoCarmelo.TenantsFixtures do
  @moduledoc """
  Define helpers de teste para criação de fraternidades (tenants).
  """

  alias GestaoCarmelo.Repo
  alias GestaoCarmelo.Tenants.Tenant

  def unique_tenant_slug do
    "fraternidade-#{System.unique_integer([:positive])}"
  end

  def valid_tenant_attributes(attrs \\ %{}) do
    slug = unique_tenant_slug()

    Enum.into(attrs, %{
      display_name: "Fraternidade #{slug}",
      slug: slug,
      active: true
    })
  end

  def tenant_fixture(attrs \\ %{}) do
    validated_attrs = valid_tenant_attributes(attrs)

    %Tenant{}
    |> Ecto.Changeset.change(validated_attrs)
    |> Repo.insert!()
  end
end
