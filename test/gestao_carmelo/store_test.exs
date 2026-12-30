defmodule GestaoCarmelo.StoreTest do
  use GestaoCarmelo.DataCase, async: true

  alias GestaoCarmelo.Accounts.{Scope, User}
  alias GestaoCarmelo.Repo
  alias GestaoCarmelo.Store
  alias GestaoCarmelo.Tenants.Tenant

  defp insert_tenant!(slug, enabled_modules) do
    Repo.insert!(%Tenant{
      slug: slug,
      display_name: "Fraternidade #{slug}",
      active: true,
      enabled_modules: enabled_modules
    })
  end

  defp insert_user!(tenant, role) do
    unique = System.unique_integer([:positive])

    Repo.insert!(%User{
      email: "store-#{role}-#{unique}@example.com",
      full_name: "Usuário #{unique}",
      role: role,
      tenant_id: tenant && tenant.id,
      active: true
    })
  end

  defp build_scope(user, tenant), do: %Scope{user: user, tenant: tenant}

  describe "lojinha (feature flag :store, RBAC e catálogo público)" do
    setup do
      t_on = insert_tenant!("loja-on-#{System.unique_integer([:positive])}", %{"store" => true})

      t_off =
        insert_tenant!("loja-off-#{System.unique_integer([:positive])}", %{"store" => false})

      t_other =
        insert_tenant!("loja-other-#{System.unique_integer([:positive])}", %{"store" => true})

      %{
        t_on: t_on,
        t_off: t_off,
        dir_on: build_scope(insert_user!(t_on, :diretoria), t_on),
        mem_on: build_scope(insert_user!(t_on, :membro), t_on),
        dir_off: build_scope(insert_user!(t_off, :diretoria), t_off),
        dir_other: build_scope(insert_user!(t_other, :diretoria), t_other)
      }
    end

    test "bloqueia gestão e catálogo quando a feature flag :store está desativada", ctx do
      assert {:error, :unauthorized} =
               Store.create_product(ctx.dir_off, %{
                 name: "Escapulário",
                 category: "Artigos",
                 price_cents: 2500,
                 stock_quantity: 5
               })

      assert {:error, :store_disabled} = Store.list_public_catalog_by_slug(ctx.t_off.slug)
      assert {:error, :not_found} = Store.list_public_catalog_by_slug("slug-inexistente")
    end

    test "membro não pode gerenciar produtos", ctx do
      assert {:error, :unauthorized} =
               Store.create_product(ctx.mem_on, %{
                 name: "Terço",
                 category: "Artigos",
                 price_cents: 1500,
                 stock_quantity: 2
               })
    end

    test "catálogo público lista apenas produtos ativos do tenant correto", ctx do
      {:ok, active_prod} =
        Store.create_product(ctx.dir_on, %{
          name: "Escapulário Carmelo",
          category: "Artigos",
          price_cents: 2500,
          stock_quantity: 10
        })

      {:ok, paused_prod} =
        Store.create_product(ctx.dir_on, %{
          name: "Camisa Esgotada",
          category: "Vestuário",
          price_cents: 5000,
          stock_quantity: 0
        })

      assert {:ok, _} = Store.toggle_product_active(ctx.dir_on, paused_prod.id)

      assert {:ok, tenant, catalog} = Store.list_public_catalog_by_slug(ctx.t_on.slug)
      assert tenant.id == ctx.t_on.id
      assert Enum.map(catalog, & &1.id) == [active_prod.id]

      # Outro tenant não consegue pausar nem remover o produto
      assert {:error, :not_found} = Store.toggle_product_active(ctx.dir_other, active_prod.id)
      assert {:error, :not_found} = Store.delete_product(ctx.dir_other, active_prod.id)
    end
  end
end
