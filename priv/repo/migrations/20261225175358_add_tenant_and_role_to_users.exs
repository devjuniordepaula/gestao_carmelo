defmodule GestaoCarmelo.Repo.Migrations.AddTenantAndRoleToUsers do
  use Ecto.Migration

  def change do
    alter table(:users) do
      add :tenant_id, references(:tenants, on_delete: :restrict)
      add :full_name, :string
      add :role, :string, null: false, default: "membro"
      add :must_change_password, :boolean, null: false, default: true
      add :active, :boolean, null: false, default: true
    end

    create index(:users, [:tenant_id])
    create index(:users, [:tenant_id, :role])
  end
end
