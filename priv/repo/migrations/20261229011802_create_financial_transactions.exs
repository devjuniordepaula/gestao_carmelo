defmodule GestaoCarmelo.Repo.Migrations.CreateFinancialTransactions do
  use Ecto.Migration

  def change do
    create table(:financial_transactions) do
      add :tenant_id, references(:tenants, on_delete: :delete_all), null: false
      add :created_by_id, references(:users, on_delete: :nilify_all)
      add :type, :string, null: false
      add :category, :string, null: false
      add :description, :string, null: false
      add :amount_cents, :integer, null: false
      add :occurred_on, :date, null: false
      add :status, :string, null: false, default: "paid"

      timestamps(type: :utc_datetime)
    end

    create index(:financial_transactions, [:tenant_id])
    create index(:financial_transactions, [:tenant_id, :occurred_on])
    create index(:financial_transactions, [:tenant_id, :type])
  end
end
