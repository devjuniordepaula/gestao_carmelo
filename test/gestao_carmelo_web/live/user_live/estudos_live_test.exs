defmodule GestaoCarmeloWeb.EstudosLiveTest do
  use GestaoCarmeloWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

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
      email: "est-lv-#{role}-#{unique}@example.com",
      full_name: "Usuário #{unique}",
      role: role,
      tenant_id: tenant.id,
      confirmed_at: DateTime.utc_now() |> DateTime.truncate(:second),
      active: true
    })
  end

  describe "/estudos" do
    test "redireciona visitante não autenticado para login", %{conn: conn} do
      assert {:error, {:redirect, %{to: to}}} = live(conn, ~p"/estudos")
      assert to == ~p"/users/log-in"
    end

    test "membro lê materiais publicados mas não vê formulário de publicação", %{conn: conn} do
      tenant = insert_tenant!("est-lv-#{System.unique_integer([:positive])}")
      diretoria = insert_user!(tenant, :diretoria)
      membro = insert_user!(tenant, :membro)

      {:ok, _mat} =
        Studies.create_material(%Scope{user: diretoria, tenant: tenant}, %{
          title: "Caminho de Perfeição",
          category: "Espiritualidade",
          resource_url: "https://example.com/caminho.pdf",
          published_on: Date.utc_today()
        })

      {:ok, _view, html} =
        conn
        |> log_in_user(membro)
        |> live(~p"/estudos")

      assert html =~ "Caminho de Perfeição"
      assert html =~ "Abrir material"
      refute html =~ "study_material_form"
      refute html =~ "Publicar novo material"
      refute html =~ "Remover"
    end

    test "diretoria publica material e filtra por categoria", %{conn: conn} do
      tenant = insert_tenant!("est-lv-dir-#{System.unique_integer([:positive])}")
      diretoria = insert_user!(tenant, :diretoria)

      {:ok, view, _html} =
        conn
        |> log_in_user(diretoria)
        |> live(~p"/estudos")

      rendered =
        view
        |> form("#study_material_form",
          material: %{
            title: "Estudo da Regra",
            category: "Regra",
            resource_url: "https://example.com/regra.pdf",
            published_on: Date.to_iso8601(Date.utc_today()),
            summary: "Leitura do capítulo 1"
          }
        )
        |> render_submit()

      assert rendered =~ "Material de estudo publicado com sucesso."
      assert rendered =~ "Estudo da Regra"

      filtered =
        view
        |> element("button[phx-value-category='Regra']")
        |> render_click()

      assert filtered =~ "Estudo da Regra"
    end
  end
end
