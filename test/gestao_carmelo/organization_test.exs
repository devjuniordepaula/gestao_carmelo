defmodule GestaoCarmelo.OrganizationTest do
  use GestaoCarmelo.DataCase, async: true

  alias GestaoCarmelo.Accounts.{Scope, User}
  alias GestaoCarmelo.Organization
  alias GestaoCarmelo.Repo
  alias GestaoCarmelo.Tenants.Tenant

  defp insert_tenant!(slug, opts \\ []) do
    Repo.insert!(%Tenant{
      slug: slug,
      display_name: Keyword.get(opts, :display_name, "Fraternidade #{slug}"),
      active: Keyword.get(opts, :active, true),
      enabled_modules: Keyword.get(opts, :enabled_modules, %{})
    })
  end

  defp insert_user!(tenant, role, email \\ nil) do
    unique = System.unique_integer([:positive])

    Repo.insert!(%User{
      email: email || "user-#{role}-#{unique}@example.com",
      full_name: "Usuário #{unique}",
      role: role,
      tenant_id: tenant && tenant.id,
      active: true
    })
  end

  defp build_scope(user, tenant), do: %Scope{user: user, tenant: tenant}

  describe "isolamento por tenant e RBAC" do
    setup do
      t1 = insert_tenant!("carmelo-a-#{System.unique_integer([:positive])}")
      t2 = insert_tenant!("carmelo-b-#{System.unique_integer([:positive])}")

      dir_t1 = build_scope(insert_user!(t1, :diretoria), t1)
      mem_t1 = build_scope(insert_user!(t1, :membro), t1)
      dir_t2 = build_scope(insert_user!(t2, :diretoria), t2)

      %{t1: t1, t2: t2, dir_t1: dir_t1, mem_t1: mem_t1, dir_t2: dir_t2}
    end

    test "diretoria cria cargo e apenas membros do mesmo tenant visualizam", ctx do
      assert {:ok, pos} =
               Organization.create_position(ctx.dir_t1, %{
                 title: "Prior",
                 area: "Coordenação",
                 level: 1,
                 user_id: ctx.mem_t1.user.id
               })

      assert [listed] = Organization.list_positions(ctx.mem_t1)
      assert listed.id == pos.id
      assert Organization.list_positions(ctx.dir_t2) == []
    end

    test "membro não pode criar nem remover cargos", ctx do
      {:ok, pos} =
        Organization.create_position(ctx.dir_t1, %{title: "Secretário", area: "Geral", level: 2})

      assert {:error, :unauthorized} =
               Organization.create_position(ctx.mem_t1, %{
                 title: "Invasor",
                 area: "Geral",
                 level: 3
               })

      assert {:error, :unauthorized} = Organization.delete_position(ctx.mem_t1, pos.id)
    end

    test "bloqueia vínculo de usuário de outro tenant", ctx do
      assert {:error, :invalid_user} =
               Organization.create_position(ctx.dir_t1, %{
                 title: "Tesoureiro",
                 area: "Financeiro",
                 level: 2,
                 user_id: ctx.dir_t2.user.id
               })
    end

    test "diretoria de outro tenant não remove cargo alheio", ctx do
      {:ok, pos} =
        Organization.create_position(ctx.dir_t1, %{title: "Formador", area: "Formação", level: 2})

      assert {:error, :not_found} = Organization.delete_position(ctx.dir_t2, pos.id)
      assert {:ok, _} = Organization.delete_position(ctx.dir_t1, pos.id)
    end
  end
end
