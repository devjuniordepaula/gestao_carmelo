defmodule GestaoCarmelo.StudiesTest do
  use GestaoCarmelo.DataCase, async: true

  alias GestaoCarmelo.Accounts.{Scope, User}
  alias GestaoCarmelo.Repo
  alias GestaoCarmelo.Studies
  alias GestaoCarmelo.Tenants.Tenant

  defp insert_tenant!(slug) do
    Repo.insert!(%Tenant{
      slug: slug,
      display_name: "Fraternidade #{slug}",
      active: true,
      enabled_modules: %{}
    })
  end

  defp insert_user!(tenant, role) do
    unique = System.unique_integer([:positive])

    Repo.insert!(%User{
      email: "study-#{role}-#{unique}@example.com",
      full_name: "Usuário #{unique}",
      role: role,
      tenant_id: tenant && tenant.id,
      active: true
    })
  end

  defp build_scope(user, tenant), do: %Scope{user: user, tenant: tenant}

  describe "isolamento por tenant, RBAC e URL segura" do
    setup do
      t1 = insert_tenant!("estudos-a-#{System.unique_integer([:positive])}")
      t2 = insert_tenant!("estudos-b-#{System.unique_integer([:positive])}")

      dir_t1 = build_scope(insert_user!(t1, :diretoria), t1)
      mem_t1 = build_scope(insert_user!(t1, :membro), t1)
      dir_t2 = build_scope(insert_user!(t2, :diretoria), t2)

      %{dir_t1: dir_t1, mem_t1: mem_t1, dir_t2: dir_t2}
    end

    test "diretoria publica material e membro do mesmo tenant lê", ctx do
      attrs = %{
        title: "Castelo Interior",
        category: "Espiritualidade",
        resource_url: "https://example.com/castelo.pdf",
        published_on: Date.utc_today()
      }

      assert {:ok, material} = Studies.create_material(ctx.dir_t1, attrs)
      assert [listed] = Studies.list_materials(ctx.mem_t1)
      assert listed.id == material.id
      assert Studies.list_materials(ctx.dir_t2) == []
    end

    test "rejeita URLs inseguras (ex.: javascript:)", ctx do
      attrs = %{
        title: "Material Inválido",
        category: "Formação",
        resource_url: "javascript:alert(1)",
        published_on: Date.utc_today()
      }

      assert {:error, changeset} = Studies.create_material(ctx.dir_t1, attrs)
      assert "deve começar com http:// ou https://" in errors_on(changeset).resource_url
    end

    test "membro não pode criar nem remover material", ctx do
      {:ok, material} =
        Studies.create_material(ctx.dir_t1, %{
          title: "Regra do Carmo",
          category: "Regra",
          published_on: Date.utc_today()
        })

      assert {:error, :unauthorized} =
               Studies.create_material(ctx.mem_t1, %{
                 title: "Tentativa",
                 category: "Regra",
                 published_on: Date.utc_today()
               })

      assert {:error, :unauthorized} = Studies.delete_material(ctx.mem_t1, material.id)
    end

    test "diretoria de outro tenant não remove material alheio", ctx do
      {:ok, material} =
        Studies.create_material(ctx.dir_t1, %{
          title: "Documento Interno",
          category: "Formação",
          published_on: Date.utc_today()
        })

      assert {:error, :not_found} = Studies.delete_material(ctx.dir_t2, material.id)
      assert {:ok, _} = Studies.delete_material(ctx.dir_t1, material.id)
    end
  end
end
