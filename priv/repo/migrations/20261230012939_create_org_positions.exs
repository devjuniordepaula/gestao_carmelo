defmodule GestaoCarmelo.Repo.Migrations.CreateOrgPositions do
  use Ecto.Migration

  def change do
    create table(:org_positions) do
      add :tenant_id, references(:tenants, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :nilify_all)
      add :title, :string, null: false
      add :area, :string, null: false, default: "Coordenação"
      add :level, :integer, null: false, default: 1
      add :term_label, :string
      add :notes, :string

      timestamps(type: :utc_datetime)
    end

    create index(:org_positions, [:tenant_id])
    create index(:org_positions, [:tenant_id, :level])
  end
end
