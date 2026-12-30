defmodule GestaoCarmelo.Repo.Migrations.CreateStoreProducts do
  use Ecto.Migration

  def change do
    create table(:store_products) do
      add :tenant_id, references(:tenants, on_delete: :delete_all), null: false
      add :name, :string, null: false
      add :description, :text
      add :category, :string, null: false, default: "Geral"
      add :price_cents, :integer, null: false
      add :stock_quantity, :integer, null: false, default: 0
      add :image_url, :string
      add :active, :boolean, null: false, default: true

      timestamps(type: :utc_datetime)
    end

    create index(:store_products, [:tenant_id])
    create index(:store_products, [:tenant_id, :active])
    create index(:store_products, [:tenant_id, :category])
  end
end
