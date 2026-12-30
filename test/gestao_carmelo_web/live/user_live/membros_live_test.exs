defmodule GestaoCarmeloWeb.MembrosLiveTest do
  use GestaoCarmeloWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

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
      email: "mem-lv-#{role}-#{unique}@example.com",
      full_name: "Usuário #{unique}",
      role: role,
      tenant_id: tenant.id,
      confirmed_at: DateTime.utc_now() |> DateTime.truncate(:second),
      active: true
    })
  end

  describe "/membros" do
    test "bloqueia acesso de usuário com perfil :membro", %{conn: conn} do
      tenant = insert_tenant!("mem-block-#{System.unique_integer([:positive])}")
      membro = insert_user!(tenant, :membro)

      assert {:error, {:redirect, _}} =
               conn
               |> log_in_user(membro)
               |> live(~p"/membros")
    end

    test "diretoria cadastra membro e registra presença na aba Controle de Presença", %{
      conn: conn
    } do
      tenant = insert_tenant!("mem-dir-#{System.unique_integer([:positive])}")
      diretoria = insert_user!(tenant, :diretoria)

      {:ok, view, html} =
        conn
        |> log_in_user(diretoria)
        |> live(~p"/membros")

      assert html =~ "Membros e Presença"

      after_create =
        view
        |> form("#member_form",
          member: %{
            full_name: "Teresa de Jesus",
            formation_group: "Aspirantes",
            parish: "Paróquia do Carmo",
            phone: "(85) 99999-0000"
          }
        )
        |> render_submit()

      assert after_create =~ "Membro cadastrado com sucesso."
      assert after_create =~ "Teresa de Jesus"

      [member] = Members.list_members(%Scope{user: diretoria, tenant: tenant})

      # Alterna para aba de controle de presença
      view
      |> element("button[phx-value-tab='presenca']")
      |> render_click()

      view
      |> element("#attendance-row-#{member.id} button[phx-value-status='present']")
      |> render_click()

      att_map =
        Members.list_attendances_map(%Scope{user: diretoria, tenant: tenant}, Date.utc_today())

      assert att_map[member.id].status == :present
    end
  end
end
