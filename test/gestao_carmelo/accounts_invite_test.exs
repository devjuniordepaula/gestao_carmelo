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
    url_fun = fn token -> "http://localhost:4000/convite/#{token}" end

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
    url_fun = fn token -> "http://localhost:4000/convite/#{token}" end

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
    url_fun = fn token -> "http://localhost:4000/convite/#{token}" end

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

  test "aceita convite, define senha e invalida token para reuso", %{
    super_scope: super_scope,
    tenant_a: tenant_a
  } do
    parent = self()

    url_fun = fn token ->
      send(parent, {:token, token})
      "http://localhost:4000/convite/#{token}"
    end

    assert {:ok, user} =
             Accounts.invite_user(
               super_scope,
               %{
                 "email" => "aceite@teste.local",
                 "full_name" => "Usuario Aceite",
                 "role" => "membro",
                 "tenant_id" => tenant_a.id
               },
               url_fun
             )

    assert_received {:token, token}
    assert %GestaoCarmelo.Accounts.User{id: user_id} = Accounts.get_user_by_invite_token(token)
    assert user_id == user.id

    assert {:ok, updated} =
             Accounts.accept_invite(user, %{
               "password" => "Senha@Segura123",
               "password_confirmation" => "Senha@Segura123"
             })

    assert updated.must_change_password == false
    refute is_nil(updated.confirmed_at)
    assert GestaoCarmelo.Accounts.User.valid_password?(updated, "Senha@Segura123")
    # Token deve ter sido invalidado (uso unico)
    assert is_nil(Accounts.get_user_by_invite_token(token))
  end

  test "rejeita aceite com senha curta sem queimar o token", %{
    super_scope: super_scope,
    tenant_a: tenant_a
  } do
    parent = self()

    url_fun = fn token ->
      send(parent, {:token, token})
      "http://localhost:4000/convite/#{token}"
    end

    assert {:ok, user} =
             Accounts.invite_user(
               super_scope,
               %{
                 "email" => "curta@teste.local",
                 "full_name" => "Senha Curta",
                 "role" => "membro",
                 "tenant_id" => tenant_a.id
               },
               url_fun
             )

    assert_received {:token, token}

    assert {:error, changeset} =
             Accounts.accept_invite(user, %{
               "password" => "123",
               "password_confirmation" => "123"
             })

    assert %{password: [_ | _]} = errors_on(changeset)
    # Token continua valido para nova tentativa
    assert %GestaoCarmelo.Accounts.User{} = Accounts.get_user_by_invite_token(token)
  end

  test "rejeita senha sem maiuscula, numero ou caractere especial", %{
    super_scope: super_scope,
    tenant_a: tenant_a
  } do
    parent = self()

    url_fun = fn token ->
      send(parent, {:token, token})
      "http://localhost:4000/convite/#{token}"
    end

    assert {:ok, user} =
             Accounts.invite_user(
               super_scope,
               %{
                 "email" => "fraca@teste.local",
                 "full_name" => "Senha Fraca",
                 "role" => "membro",
                 "tenant_id" => tenant_a.id
               },
               url_fun
             )

    assert_received {:token, _token}

    assert {:error, changeset} =
             Accounts.accept_invite(user, %{
               "password" => "senhasimplessemnada",
               "password_confirmation" => "senhasimplessemnada"
             })

    assert %{password: errors} = errors_on(changeset)
    assert Enum.any?(errors, &String.contains?(&1, "maiúscula"))
    assert Enum.any?(errors, &String.contains?(&1, "número"))
    assert Enum.any?(errors, &String.contains?(&1, "especial"))
  end

  test "cancela convite pendente e invalida token", %{
    super_scope: super_scope,
    tenant_a: tenant_a
  } do
    parent = self()

    url_fun = fn token ->
      send(parent, {:token, token})
      "http://localhost:4000/convite/#{token}"
    end

    assert {:ok, user} =
             Accounts.invite_user(
               super_scope,
               %{
                 "email" => "errado@teste.local",
                 "full_name" => "Email Errado",
                 "role" => "membro",
                 "tenant_id" => tenant_a.id
               },
               url_fun
             )

    assert_received {:token, token}
    assert {:ok, _} = Accounts.cancel_invite(super_scope, user.id)

    assert is_nil(Accounts.get_user_by_id(user.id))
    assert is_nil(Accounts.get_user_by_invite_token(token))
  end

  test "diretoria nao consegue cancelar convite de outro tenant (isolamento)", %{
    super_scope: super_scope,
    diretoria_a_scope: diretoria_a_scope,
    tenant_b: tenant_b
  } do
    url_fun = fn token -> "http://localhost:4000/convite/#{token}" end

    assert {:ok, user_b} =
             Accounts.invite_user(
               super_scope,
               %{
                 "email" => "convite-b@teste.local",
                 "full_name" => "Convidado B",
                 "role" => "membro",
                 "tenant_id" => tenant_b.id
               },
               url_fun
             )

    assert {:error, :unauthorized} = Accounts.cancel_invite(diretoria_a_scope, user_b.id)
    assert %GestaoCarmelo.Accounts.User{} = Accounts.get_user_by_id(user_b.id)
  end

  test "nao permite cancelar convite ja aceito", %{
    super_scope: super_scope,
    tenant_a: tenant_a
  } do
    url_fun = fn token -> "http://localhost:4000/convite/#{token}" end

    assert {:ok, user} =
             Accounts.invite_user(
               super_scope,
               %{
                 "email" => "ja-aceito@teste.local",
                 "full_name" => "Ja Aceito",
                 "role" => "membro",
                 "tenant_id" => tenant_a.id
               },
               url_fun
             )

    assert {:ok, accepted} =
             Accounts.accept_invite(user, %{
               "password" => "Senha@Segura123",
               "password_confirmation" => "Senha@Segura123"
             })

    assert {:error, :already_accepted} = Accounts.cancel_invite(super_scope, accepted.id)
    assert %GestaoCarmelo.Accounts.User{} = Accounts.get_user_by_id(accepted.id)
  end

  test "desativa usuario ativo, remove tokens e permite reativar", %{
    super_scope: super_scope,
    tenant_a: tenant_a
  } do
    url_fun = fn token -> "http://localhost:4000/convite/#{token}" end

    assert {:ok, user} =
             Accounts.invite_user(
               super_scope,
               %{
                 "email" => "inativar@teste.local",
                 "full_name" => "Usuario Inativar",
                 "role" => "membro",
                 "tenant_id" => tenant_a.id
               },
               url_fun
             )

    assert {:ok, accepted} =
             Accounts.accept_invite(user, %{
               "password" => "Senha@Segura123",
               "password_confirmation" => "Senha@Segura123"
             })

    session_token = Accounts.generate_user_session_token(accepted)
    refute is_nil(Accounts.get_user_by_session_token(session_token))

    assert {:ok, deactivated, expired_tokens} =
             Accounts.set_user_active(super_scope, accepted.id, false)

    assert deactivated.active == false
    assert length(expired_tokens) >= 1
    assert is_nil(Accounts.get_user_by_session_token(session_token))

    assert {:ok, reactivated, []} =
             Accounts.set_user_active(super_scope, accepted.id, true)

    assert reactivated.active == true
  end

  test "impede que usuario desative a propria conta", %{super_scope: super_scope} do
    assert {:error, :cannot_deactivate_self} =
             Accounts.set_user_active(super_scope, super_scope.user.id, false)
  end

  test "diretoria nao consegue desativar usuario de outro tenant", %{
    super_scope: super_scope,
    diretoria_a_scope: diretoria_a_scope,
    tenant_b: tenant_b
  } do
    url_fun = fn token -> "http://localhost:4000/convite/#{token}" end

    assert {:ok, user_b} =
             Accounts.invite_user(
               super_scope,
               %{
                 "email" => "ativo-b@teste.local",
                 "full_name" => "Ativo B",
                 "role" => "membro",
                 "tenant_id" => tenant_b.id
               },
               url_fun
             )

    assert {:error, :unauthorized} =
             Accounts.set_user_active(diretoria_a_scope, user_b.id, false)
  end
end
