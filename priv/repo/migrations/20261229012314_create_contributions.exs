defmodule GestaoCarmelo.Repo.Migrations.CreateContributions do
  use Ecto.Migration

  def change do
    create table(:contributions) do
      add :tenant_id, references(:tenants, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :transaction_id, references(:financial_transactions, on_delete: :nilify_all)
      add :reference_month, :date, null: false
      add :amount_cents, :integer, null: false
      add :due_date, :date, null: false
      add :paid_at, :utc_datetime
      add :status, :string, null: false, default: "pending"
      add :notes, :string

      timestamps(type: :utc_datetime)
    end

    create index(:contributions, [:tenant_id])
    create index(:contributions, [:tenant_id, :reference_month])
    create index(:contributions, [:tenant_id, :status])
    create unique_index(:contributions, [:tenant_id, :user_id, :reference_month])
  end
end
