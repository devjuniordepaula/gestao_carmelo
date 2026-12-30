defmodule GestaoCarmelo.MembersTest do
  use GestaoCarmelo.DataCase, async: true

  alias GestaoCarmelo.Accounts.{Scope, User}
  alias GestaoCarmelo.Members
  alias GestaoCarmelo.Repo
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
      email: "member-ctx-#{role}-#{unique}@example.com",
      full_name: "Usuário #{unique}",
      role: role,
      tenant_id: tenant && tenant.id,
      active: true
    })
  end

  defp build_scope(user, tenant), do: %Scope{user: user, tenant: tenant}

  describe "cadastro de membros e presença (isolamento e RBAC)" do
    setup do
      t1 = insert_tenant!("membros-a-#{System.unique_integer([:positive])}")
      t2 = insert_tenant!("membros-b-#{System.unique_integer([:positive])}")

      dir_t1 = build_scope(insert_user!(t1, :diretoria), t1)
      mem_t1 = build_scope(insert_user!(t1, :membro), t1)
      dir_t2 = build_scope(insert_user!(t2, :diretoria), t2)

      %{dir_t1: dir_t1, mem_t1: mem_t1, dir_t2: dir_t2}
    end

    test "apenas diretoria/super_admin cadastra e lista membros", ctx do
      assert {:ok, member} =
               Members.create_member(ctx.dir_t1, %{
                 full_name: "Maria de Lourdes",
                 formation_group: "Aspirantes",
                 parish: "Nossa Senhora do Carmo"
               })

      assert [listed] = Members.list_members(ctx.dir_t1)
      assert listed.id == member.id

      assert Members.list_members(ctx.mem_t1) == []
      assert Members.list_members(ctx.dir_t2) == []

      assert {:error, :unauthorized} =
               Members.create_member(ctx.mem_t1, %{
                 full_name: "Sem Permissão",
                 formation_group: "Aspirantes"
               })
    end

    test "presença é registrada/atualizada e isolada por tenant", ctx do
      {:ok, member} =
        Members.create_member(ctx.dir_t1, %{
          full_name: "José Carlos",
          formation_group: "Formação I"
        })

      today = Date.utc_today()

      assert {:ok, att} = Members.record_attendance(ctx.dir_t1, member.id, today, :present)
      assert att.status == :present

      # Atualiza o mesmo registro na mesma data (upsert)
      assert {:ok, updated} = Members.record_attendance(ctx.dir_t1, member.id, today, :justified)
      assert updated.id == att.id
      assert updated.status == :justified

      # Outro tenant não consegue registrar presença nem ler o mapa
      assert {:error, :not_found} =
               Members.record_attendance(ctx.dir_t2, member.id, today, :absent)

      assert Members.list_attendances_map(ctx.dir_t2, today) == %{}
      assert Members.list_attendances_map(ctx.mem_t1, today) == %{}
    end

    test "diretoria de outro tenant não remove membro alheio", ctx do
      {:ok, member} =
        Members.create_member(ctx.dir_t1, %{
          full_name: "Ana Teresa",
          formation_group: "Profissão"
        })

      assert {:error, :not_found} = Members.delete_member(ctx.dir_t2, member.id)
      assert {:error, :unauthorized} = Members.delete_member(ctx.mem_t1, member.id)
      assert {:ok, _} = Members.delete_member(ctx.dir_t1, member.id)
    end
  end
end
