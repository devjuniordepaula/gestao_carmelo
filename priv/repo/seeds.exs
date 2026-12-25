alias GestaoCarmelo.Repo
alias GestaoCarmelo.Tenants.Tenant
alias GestaoCarmelo.Accounts.User

# 1. Tenant inicial (Fraternidade de desenvolvimento, com lojinha habilitada)
tenant =
  case Repo.get_by(Tenant, slug: "sao-jose") do
    nil ->
      %Tenant{}
      |> Tenant.changeset(%{
        slug: "sao-jose",
        display_name: "FENSC - Grupo São José",
        logo_url: nil,
        enabled_modules: %{"store" => true},
        active: true
      })
      |> Repo.insert!()

    existing ->
      existing
  end

# 2. Função auxiliar idempotente para criar usuários de teste
seed_user = fn attrs ->
  case Repo.get_by(User, email: attrs.email) do
    nil ->
      now = DateTime.utc_now(:second)

      %User{
        email: attrs.email,
        full_name: attrs.full_name,
        role: attrs.role,
        tenant_id: attrs.tenant_id,
        active: true,
        must_change_password: false,
        confirmed_at: now,
        hashed_password: Pbkdf2.hash_pwd_salt(attrs.password)
      }
      |> Repo.insert!()

    existing ->
      existing
  end
end

# 3. Usuários de teste (um para cada papel do RBAC)
seed_user.(%{
  email: "admin@gestaocarmelo.local",
  full_name: "Super Admin",
  role: :super_admin,
  tenant_id: nil,
  password: "Password123!"
})

seed_user.(%{
  email: "diretoria@saojose.local",
  full_name: "Coordenação São José",
  role: :diretoria,
  tenant_id: tenant.id,
  password: "Password123!"
})

seed_user.(%{
  email: "membro@saojose.local",
  full_name: "Membro Exemplo",
  role: :membro,
  tenant_id: tenant.id,
  password: "Password123!"
})

IO.puts("Seeds concluídos! Tenant: #{tenant.slug}")
