defmodule GestaoCarmelo.Repo.Migrations.CreateAuditLogs do
  use Ecto.Migration

  def change do
    create table(:audit_logs) do
      add :tenant_id, references(:tenants, on_delete: :delete_all), null: false
      add :actor_id, references(:users, on_delete: :nilify_all)
      add :action, :string, null: false
      add :resource, :string, null: false
      add :resource_id, :string
      add :metadata, :map, default: %{}, null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:audit_logs, [:tenant_id])
    create index(:audit_logs, [:tenant_id, :inserted_at])
    create index(:audit_logs, [:tenant_id, :resource])
  end
end
