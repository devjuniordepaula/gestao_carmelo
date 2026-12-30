defmodule GestaoCarmeloWeb.StoreLiveTest do
  use GestaoCarmeloWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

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
      email: "store-lv-#{role}-#{unique}@example.com",
      full_name: "Usuário #{unique}",
      role: role,
      tenant_id: tenant.id,
      confirmed_at: DateTime.utc_now() |> DateTime.truncate(:second),
      active: true
    })
  end

  describe "/loja/gestao" do
    test "bloqueia diretoria quando a feature flag :store está desativada", %{conn: conn} do
      tenant =
        insert_tenant!("loja-lv-off-#{System.unique_integer([:positive])}", %{"store" => false})

      diretoria = insert_user!(tenant, :diretoria)

      assert {:error, {:redirect, _}} =
               conn
               |> log_in_user(diretoria)
               |> live(~p"/loja/gestao")
    end

    test "bloqueia acesso de :membro mesmo com a lojinha ativa", %{conn: conn} do
      tenant =
        insert_tenant!("loja-lv-mem-#{System.unique_integer([:positive])}", %{"store" => true})

      membro = insert_user!(tenant, :membro)

      assert {:error, {:redirect, _}} =
               conn
               |> log_in_user(membro)
               |> live(~p"/loja/gestao")
    end

    test "diretoria cadastra produto e pausa pela interface", %{conn: conn} do
      tenant =
        insert_tenant!("loja-lv-on-#{System.unique_integer([:positive])}", %{"store" => true})

      diretoria = insert_user!(tenant, :diretoria)

      {:ok, view, html} =
        conn
        |> log_in_user(diretoria)
        |> live(~p"/loja/gestao")

      assert html =~ "Lojinha da Fraternidade"

      after_create =
        view
        |> form("#product_form",
          product: %{
            name: "Escapulário Marrom",
            category: "Artigos",
            price_cents: "25,00",
            stock_quantity: "8",
            description: "Escapulário tradicional"
          }
        )
        |> render_submit()

      assert after_create =~ "Produto cadastrado na lojinha."
      assert after_create =~ "Escapulário Marrom"

      [product] = Store.list_products(%Scope{user: diretoria, tenant: tenant})

      after_pause =
        view
        |> element("#product-#{product.id} button", "Pausar")
        |> render_click()

      assert after_pause =~ "Produto pausado."
    end
  end

  describe "/:slug/loja (catálogo público)" do
    test "exibe apenas produtos ativos quando a lojinha está habilitada", %{conn: conn} do
      tenant = insert_tenant!("cat-on-#{System.unique_integer([:positive])}", %{"store" => true})
      diretoria = insert_user!(tenant, :diretoria)
      scope = %Scope{user: diretoria, tenant: tenant}

      {:ok, _ativo} =
        Store.create_product(scope, %{
          name: "Livro Santa Teresa",
          category: "Livros",
          price_cents: 4500,
          stock_quantity: 3
        })

      {:ok, pausado} =
        Store.create_product(scope, %{
          name: "Item Pausado",
          category: "Artigos",
          price_cents: 1000,
          stock_quantity: 0
        })

      {:ok, _} = Store.toggle_product_active(scope, pausado.id)

      {:ok, _view, html} = live(conn, ~p"/#{tenant.slug}/loja")

      assert html =~ "Livro Santa Teresa"
      assert html =~ "R$ 45,00"
      refute html =~ "Item Pausado"
    end

    test "mostra tela de indisponível quando feature flag está desligada", %{conn: conn} do
      tenant =
        insert_tenant!("cat-off-#{System.unique_integer([:positive])}", %{"store" => false})

      {:ok, _view, html} = live(conn, ~p"/#{tenant.slug}/loja")

      assert html =~ "Lojinha indisponível"
    end
  end
end
