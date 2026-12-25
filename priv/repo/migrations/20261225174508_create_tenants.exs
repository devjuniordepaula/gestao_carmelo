defmodule GestaoCarmelo.Repo.Migrations.CreateTenants do
  use Ecto.Migration

  def change do
    create table(:tenants) do
      add :slug, :string, null: false
      add :display_name, :string, null: false
      add :logo_url, :string
      add :enabled_modules, :map, null: false, default: %{"store" => false}
      add :active, :boolean, null: false, default: true

      timestamps(type: :utc_datetime)
    end

    create unique_index(:tenants, [:slug])
  end
end
