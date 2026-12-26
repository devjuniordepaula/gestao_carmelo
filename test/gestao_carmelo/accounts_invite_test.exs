defmodule GestaoCarmelo.AccountsInviteTest do
  use GestaoCarmelo.DataCase, async: true
  use Oban.Testing, repo: GestaoCarmelo.Repo

  alias GestaoCarmelo.Accounts
  alias GestaoCarmelo.Accounts.Scope
  alias GestaoCarmelo.Tenants
  alias GestaoCarmelo.Workers.InviteEmailWorker

  setup do
    {:ok, tenant_a} = Tenants.create_tenant(%{slug: "grupo-a", display_name: "Grupo A"})
    {:ok, tenant_b} = Tenants.create_tenant(%{slug: "grupo-b", display_name: "Grupo B"})

    {:ok, super_admin} =
      %GestaoCarmelo.Accounts.User{}
      |> GestaoCarmelo.Accounts.User.invite_changeset(%{
        email: "super@teste.local",
        full_name: "Super Admin",
        role: :super_admin
      })
      |> Repo.insert()

    {:ok, diretoria_a} =
      %GestaoCarmelo.Accounts.User{}
      |> GestaoCarmelo.Accounts.User.invite_changeset(%{
        email: "dir-a@teste.local",
        full_name: "Diretoria A",
        role: :diretoria,
        tenant_id: tenant_a.id
      })
      |> Repo.insert()

    {:ok,
     tenant_a: tenant_a,
     tenant_b: tenant_b,
     super_scope: Scope.for_user(super_admin),
     diretoria_a_scope: Scope.for_user(diretoria_a)}
  end

  test "convida usuario e enfileira job de e-mail no Oban", %{
    super_scope: super_scope,
    tenant_a: tenant_a
  } do
    url_fun = fn token -> "http://localhost:4000/users/log-in/#{token}" end

    assert {:ok, user} =
             Accounts.invite_user(
               super_scope,
               %{
                 "email" => "novo@teste.local",
                 "full_name" => "Novo Membro",
                 "role" => "membro",
                 "tenant_id" => tenant_a.id
               },
               url_fun
             )

    assert user.must_change_password == true
    assert user.tenant_id == tenant_a.id

    assert_enqueued(worker: InviteEmailWorker, args: %{user_id: user.id})
  end

  test "rejeita membro sem tenant_id (regra de borda)", %{super_scope: super_scope} do
    url_fun = fn token -> "http://localhost:4000/users/log-in/#{token}" end

    assert {:error, changeset} =
             Accounts.invite_user(
               super_scope,
               %{
                 "email" => "semtenant@teste.local",
                 "full_name" => "Sem Tenant",
                 "role" => "membro"
               },
               url_fun
             )

    assert %{tenant_id: [_]} = errors_on(changeset)
    refute_enqueued(worker: InviteEmailWorker)
  end

  test "diretoria nao consegue convidar para outro tenant (isolamento)", %{
    diretoria_a_scope: diretoria_a_scope,
    tenant_a: tenant_a,
    tenant_b: tenant_b
  } do
    url_fun = fn token -> "http://localhost:4000/users/log-in/#{token}" end

    assert {:ok, user} =
             Accounts.invite_user(
               diretoria_a_scope,
               %{
                 "email" => "tentativa@teste.local",
                 "full_name" => "Tentativa B",
                 "role" => "membro",
                 "tenant_id" => tenant_b.id
               },
               url_fun
             )

    # Deve ter sido forcado para o tenant_a
    assert user.tenant_id == tenant_a.id
  end
end
