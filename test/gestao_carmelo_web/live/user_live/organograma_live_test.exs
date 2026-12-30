defmodule GestaoCarmeloWeb.OrganogramaLiveTest do
  use GestaoCarmeloWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias GestaoCarmelo.Accounts.{Scope, User}
  alias GestaoCarmelo.Organization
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
      email: "org-lv-#{role}-#{unique}@example.com",
      full_name: "Usuário #{unique}",
      role: role,
      tenant_id: tenant.id,
      confirmed_at: DateTime.utc_now() |> DateTime.truncate(:second),
      active: true
    })
  end

  describe "/organograma" do
    test "redireciona visitante não autenticado para login", %{conn: conn} do
      assert {:error, {:redirect, %{to: to}}} = live(conn, ~p"/organograma")
      assert to == ~p"/users/log-in"
    end

    test "membro visualiza cargos em modo somente leitura (sem formulário nem remover)", %{
      conn: conn
    } do
      tenant = insert_tenant!("org-lv-#{System.unique_integer([:positive])}")
      diretoria = insert_user!(tenant, :diretoria)
      membro = insert_user!(tenant, :membro)

      {:ok, _pos} =
        Organization.create_position(%Scope{user: diretoria, tenant: tenant}, %{
          title: "Prior Local",
          area: "Coordenação",
          level: 1,
          user_id: membro.id
        })

      {:ok, _view, html} =
        conn
        |> log_in_user(membro)
        |> live(~p"/organograma")

      assert html =~ "Organograma"
      assert html =~ "Prior Local"
      refute html =~ "position_form"
      refute html =~ "Adicionar ao organograma"
      refute html =~ "Remover"
    end

    test "diretoria cria e remove cargo pela interface", %{conn: conn} do
      tenant = insert_tenant!("org-lv-dir-#{System.unique_integer([:positive])}")
      diretoria = insert_user!(tenant, :diretoria)

      {:ok, view, html} =
        conn
        |> log_in_user(diretoria)
        |> live(~p"/organograma")

      assert html =~ "Adicionar cargo / encargo"

      rendered =
        view
        |> form("#position_form",
          position: %{
            title: "Formador Geral",
            area: "Formação",
            level: "2",
            term_label: "2026 - 2028"
          }
        )
        |> render_submit()

      assert rendered =~ "Cargo adicionado ao organograma."
      assert rendered =~ "Formador Geral"

      [pos] = Organization.list_positions(%Scope{user: diretoria, tenant: tenant})

      after_delete =
        view
        |> element("#position-#{pos.id} button", "Remover")
        |> render_click()

      assert after_delete =~ "Cargo removido do organograma."
      refute after_delete =~ "Formador Geral"
    end
  end
end
